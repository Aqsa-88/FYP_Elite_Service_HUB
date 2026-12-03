import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/validators.dart';

typedef PayoutBalanceSummary = ({
  double totalEarned,
  double reservedOrPaid,
  double paidOut,
  double pendingAmount,
  double available,
});

/// Handles Provider wallet balance calculation and JazzCash / EasyPaisa / Bank payout requests.
class PayoutService {
  PayoutService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore,
        _auth = auth;

  final FirebaseFirestore? _db;
  final FirebaseAuth? _auth;

  FirebaseFirestore get _firestore => _db ?? FirebaseFirestore.instance;
  FirebaseAuth get _firebaseAuth => _auth ?? FirebaseAuth.instance;

  static const List<String> supportedMethods = [
    'JazzCash',
    'EasyPaisa',
    'Bank Transfer',
  ];

  static const double minimumPayoutPkr = 500;

  /// Calculates available, pending, and paid-out balances cleanly from earned 90% totals.
  static PayoutBalanceSummary computeBalanceSummary({
    required double totalEarned,
    required List<Map<String, dynamic>> payouts,
  }) {
    double paidOut = 0;
    double pendingAmount = 0;

    for (final p in payouts) {
      final status = (p['status'] ?? 'Pending').toString().trim().toLowerCase();
      final amount = double.tryParse((p['amount'] ?? 0).toString()) ?? 0;
      if (amount <= 0) continue;

      if (status == 'paid') {
        paidOut += amount;
      } else if (status == 'pending' || status == 'approved') {
        pendingAmount += amount;
      }
    }

    final reservedOrPaid = paidOut + pendingAmount;
    final available = math.max(0.0, totalEarned - reservedOrPaid);

    return (
      totalEarned: totalEarned,
      reservedOrPaid: reservedOrPaid,
      paidOut: paidOut,
      pendingAmount: pendingAmount,
      available: available,
    );
  }

  /// Streams the current provider's payout history sorted newest first (no composite index needed).
  Stream<List<Map<String, dynamic>>> getProviderPayouts() {
    final user = _firebaseAuth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('payout_requests')
        .where('providerId', isEqualTo: user.uid)
        .limit(500)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      list.sort((a, b) {
        final tsA = a['createdAt'] as Timestamp?;
        final tsB = b['createdAt'] as Timestamp?;
        if (tsA != null && tsB != null) return tsB.compareTo(tsA);
        return 0;
      });
      return list;
    });
  }

  /// Validates and submits a withdrawal request to the `payout_requests` queue.
  Future<void> requestPayout({
    required double amount,
    required String method,
    required String accountTitle,
    required String accountNumber,
    required double availableBalance,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('Please sign in to request a payout.');
    }
    if (!supportedMethods.contains(method)) {
      throw Exception('Please choose JazzCash, EasyPaisa, or Bank Transfer.');
    }
    if (amount < minimumPayoutPkr) {
      throw Exception('Minimum withdrawal is PKR ${minimumPayoutPkr.toInt()}.');
    }
    if (amount > availableBalance + 0.01) {
      throw Exception(
        'Amount exceeds available balance (PKR ${availableBalance.toStringAsFixed(0)}).',
      );
    }

    final cleanTitle = accountTitle.trim();
    final cleanNumber = accountNumber.trim();
    if (cleanTitle.length < 2) {
      throw Exception('Please enter a valid account title.');
    }
    if (cleanNumber.length < 7) {
      throw Exception('Please enter a valid mobile wallet or IBAN number.');
    }

    // Re-verify live server earnings across full user ledger and block concurrent Pending requests
    final txSnap = await _firestore
        .collection('transactions')
        .where('providerId', isEqualTo: user.uid)
        .limit(500)
        .get();
    final payoutSnap = await _firestore
        .collection('payout_requests')
        .where('providerId', isEqualTo: user.uid)
        .limit(500)
        .get();

    final existingPayouts = payoutSnap.docs.map((d) => d.data()).toList();
    if (existingPayouts.any((p) => (p['status'] ?? '').toString().trim().toLowerCase() == 'pending')) {
      throw Exception('You already have a pending payout request awaiting Admin processing.');
    }

    final liveEarned = AppValidators.calculateProviderEarnings(
      txSnap.docs.map((d) {
        final t = d.data();
        return (
          title: (t['title'] ?? '').toString(),
          amount: (t['amount'] ?? '0').toString(),
          userId: (t['userId'] ?? '').toString(),
          providerId: t['providerId']?.toString(),
          status: (t['status'] ?? 'Completed').toString(),
          providerEarning: double.tryParse((t['providerEarning'] ?? '').toString()),
        );
      }),
      user.uid,
    );
    final liveSummary = computeBalanceSummary(
      totalEarned: liveEarned,
      payouts: existingPayouts,
    );
    final wholeAmount = amount.floorToDouble();
    if (wholeAmount < minimumPayoutPkr || wholeAmount > liveSummary.available + 0.01) {
      throw Exception(
        'Requested amount exceeds verified balance (PKR ${liveSummary.available.toStringAsFixed(0)}).',
      );
    }

    String providerName = user.displayName?.trim() ?? '';
    if (providerName.isEmpty) {
      final userSnap = await _firestore.collection('users').doc(user.uid).get();
      providerName = (userSnap.data()?['name'] ?? 'Service Provider').toString();
    }

    await _firestore.collection('payout_requests').add({
      'providerId': user.uid,
      'providerName': providerName,
      'amount': wholeAmount,
      'method': method,
      'accountTitle': cleanTitle,
      'accountNumber': cleanNumber,
      'status': 'Pending',
      'payoutRef': null,
      'adminNote': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

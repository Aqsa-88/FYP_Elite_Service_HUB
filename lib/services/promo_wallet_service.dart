import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/transaction_model.dart';
import '../utils/validators.dart';
import 'firestore_service.dart';

typedef PromoResolution = ({
  double discountAmount,
  String code,
  String message,
  bool isValid,
  bool firstOrderOnly,
});

/// Handles Admin-managed promo codes, referral wallet credits, and post-completion provider tips.
class PromoWalletService {
  PromoWalletService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirestoreService? firestoreService,
  })  : _db = firestore,
        _auth = auth,
        _fs = firestoreService;

  final FirebaseFirestore? _db;
  final FirebaseAuth? _auth;
  final FirestoreService? _fs;

  FirebaseFirestore get _firestore => _db ?? FirebaseFirestore.instance;
  FirebaseAuth get _firebaseAuth => _auth ?? FirebaseAuth.instance;
  FirestoreService get _firestoreService => _fs ?? FirestoreService();

  static const double referralRewardPkr = 200.0;

  /// Pure promo discount resolver from an Admin `promo_codes` document or built-in defaults.
  static PromoResolution resolvePromoFromData({
    required String rawCode,
    required double grossAmount,
    Map<String, dynamic>? promoDoc,
  }) {
    final cleaned = rawCode.trim().toUpperCase();
    if (cleaned.isEmpty || grossAmount <= 0) {
      return (
        discountAmount: 0.0,
        code: cleaned,
        message: cleaned.isEmpty ? '' : 'Invalid order amount',
        isValid: false,
        firstOrderOnly: false,
      );
    }

    if (promoDoc != null) {
      if (promoDoc['isActive'] == false) {
        return (
          discountAmount: 0.0,
          code: cleaned,
          message: 'This promo code is currently inactive.',
          isValid: false,
          firstOrderOnly: false,
        );
      }
      final type = (promoDoc['discountType'] ?? 'percent').toString().toLowerCase();
      final val = double.tryParse((promoDoc['discountValue'] ?? 0).toString()) ?? 0;
      final firstOnly = promoDoc['firstOrderOnly'] == true;
      double discount = 0;
      if (type == 'flat') {
        discount = val > grossAmount ? grossAmount : val;
      } else {
        discount = (grossAmount * (val / 100)).roundToDouble();
        if (discount > grossAmount) discount = grossAmount;
      }
      return (
        discountAmount: discount,
        code: cleaned,
        message: type == 'flat'
            ? 'PKR ${discount.toStringAsFixed(0)} promo applied!'
            : '${val.toStringAsFixed(0)}% promo applied!',
        isValid: discount > 0,
        firstOrderOnly: firstOnly,
      );
    }

    final fallback = AppValidators.calculatePromoDiscount(
      rawCode: cleaned,
      grossAmount: grossAmount,
    );
    return (
      discountAmount: fallback.discountAmount,
      code: fallback.code,
      message: fallback.message,
      isValid: fallback.isValid,
      firstOrderOnly: cleaned == 'WELCOME10' || cleaned == 'FIRSTORDER',
    );
  }

  /// Validates referral code format (`ELITE-XXXXXX`) and prevents self-referral.
  static bool isValidReferralCode(String rawCode, String currentUid) {
    final cleaned = rawCode.trim().toUpperCase();
    if (!RegExp(r'^ELITE-[A-Z0-9]{4,12}$').hasMatch(cleaned)) return false;
    final myPrefix = currentUid.length >= 6
        ? 'ELITE-${currentUid.substring(0, 6).toUpperCase()}'
        : '';
    if (myPrefix.isNotEmpty && cleaned == myPrefix) return false;
    return true;
  }

  /// Resolves an Admin-created promo code from Firestore `promo_codes`, falling back to built-in codes.
  Future<PromoResolution> resolvePromoForCheckout({
    required String rawCode,
    required double grossAmount,
  }) async {
    final cleaned = rawCode.trim().toUpperCase();
    if (cleaned.isEmpty) {
      return resolvePromoFromData(rawCode: '', grossAmount: grossAmount);
    }
    try {
      final snap = await _firestore
          .collection('promo_codes')
          .where('code', isEqualTo: cleaned)
          .limit(1)
          .get();
      final doc = snap.docs.isNotEmpty ? snap.docs.first.data() : null;
      return resolvePromoFromData(
        rawCode: cleaned,
        grossAmount: grossAmount,
        promoDoc: doc,
      );
    } catch (_) {
      return resolvePromoFromData(rawCode: cleaned, grossAmount: grossAmount);
    }
  }

  Future<({double walletBalance, bool referralClaimed})> getWalletState() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return (walletBalance: 0.0, referralClaimed: false);
    final doc = await _firestore.collection('users').doc(user.uid).get();
    final data = doc.data() ?? {};
    final bal = double.tryParse((data['walletBalance'] ?? 0).toString()) ?? 0.0;
    return (
      walletBalance: bal < 0 ? 0.0 : bal,
      referralClaimed: data['referralClaimed'] == true,
    );
  }

  /// Credits PKR 200 one-time referral bonus to Customer wallet.
  Future<double> claimReferralCredit(String rawCode) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw Exception('Please sign in first.');
    final cleaned = rawCode.trim().toUpperCase();
    if (!isValidReferralCode(cleaned, user.uid)) {
      throw Exception('Enter a valid friend referral code (e.g. ELITE-ABC123), not your own.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final snap = await userRef.get();
    final data = snap.data() ?? {};
    if (data['referralClaimed'] == true) {
      throw Exception('Referral bonus has already been claimed on this account.');
    }
    final currentBal = double.tryParse((data['walletBalance'] ?? 0).toString()) ?? 0.0;
    final nextBal = currentBal + referralRewardPkr;

    await userRef.update({
      'walletBalance': nextBal,
      'referralClaimed': true,
      'referredByCode': cleaned,
    });
    return nextBal;
  }

  /// Sends a 100% provider-share Tip / Bonus on a Completed booking (0% platform commission).
  Future<void> sendProviderTip({
    required String bookingId,
    required double amount,
    String method = 'Wallet / Card Tip',
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw Exception('User not signed in.');
    if (amount < 50 || amount > 10000) {
      throw Exception('Tip must be between PKR 50 and PKR 10,000.');
    }

    final bookingRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await bookingRef.get();
    if (!snap.exists || snap.data() == null) throw Exception('Booking not found.');
    final bData = snap.data()!;
    if (bData['userId'] != user.uid) throw Exception('You can only tip on your own booking.');
    if ((bData['bookingStatus'] ?? '').toString().toLowerCase() != 'completed') {
      throw Exception('Tips can only be sent after the service is Completed.');
    }

    final existingTip = double.tryParse((bData['tipAmount'] ?? 0).toString()) ?? 0.0;
    final providerId = (bData['providerId'] ?? '').toString();
    final serviceTitle = (bData['title'] ?? 'Service').toString();

    await bookingRef.update({'tipAmount': existingTip + amount});

    await _firestoreService.saveTransaction(TransactionModel(
      id: '',
      title: 'Provider Tip ($method): $serviceTitle',
      amount: amount.toStringAsFixed(0),
      timestamp: DateTime.now(),
      status: 'Completed',
      userId: user.uid,
      providerId: providerId,
      bookingId: bookingId,
      grossAmount: amount,
      platformFee: 0.0,
      providerEarning: amount,
      commissionRate: 0.0,
      isTip: true,
      paymentMethod: method,
    ));

    if (providerId.isNotEmpty) {
      await _firestoreService.sendNotification(
        providerId,
        'You Received a Tip!',
        'Customer sent a PKR ${amount.toStringAsFixed(0)} bonus tip for "$serviceTitle" (100% yours!).',
        'payment',
        {'bookingId': bookingId},
      );
    }
  }
}

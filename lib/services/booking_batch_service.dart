import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../utils/validators.dart';
import 'cart_service.dart';
import 'firestore_service.dart';
import 'job_lifecycle_service.dart';
import 'promo_wallet_service.dart';

/// Orchestrates auto-scheduled recurring booking series & multi-service Cart batch checkouts.
class BookingBatchService {
  BookingBatchService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirestoreService? firestoreService,
  })  : _db = firestore,
        _auth = auth,
        _fs = firestoreService;

  final FirebaseFirestore? _db;
  final FirebaseAuth? _auth;
  final FirestoreService? _fs;
  static bool _checkoutInFlight = false;

  FirebaseFirestore get _firestore => _db ?? FirebaseFirestore.instance;
  FirebaseAuth get _firebaseAuth => _auth ?? FirebaseAuth.instance;
  FirestoreService get _firestoreService => _fs ?? FirestoreService();

  /// Creates the primary booking and auto-schedules upcoming occurrences for `Weekly` (4 visits)
  /// or `Monthly` (3 visits), reserving collision-safe slots for available future dates.
  Future<({String primaryBookingId, int scheduledCount})> createRecurringOrSingleBooking({
    required String providerId,
    required String serviceId,
    required String title,
    required String price,
    required String location,
    required String description,
    String? serviceImage,
    required DateTime firstDate,
    required String scheduledTime,
    required String frequency,
  }) async {
    final dates = AppValidators.generateRecurringDates(
      firstDate: firstDate,
      frequency: frequency,
    );
    final seriesId = dates.length > 1
        ? 'SERIES-${DateTime.now().millisecondsSinceEpoch}'
        : null;

    String? primaryId;
    var count = 0;
    final availableDates = <String>[];

    for (var i = 0; i < dates.length; i++) {
      final dateStr = DateFormat('dd MMM yyyy').format(dates[i]);
      if (i > 0) {
        final taken = await _firestoreService.isTimeSlotTaken(
          serviceId,
          dateStr,
          scheduledTime,
        );
        if (taken) continue;
      }
      availableDates.add(dateStr);
    }

    for (var i = 0; i < availableDates.length; i++) {
      final dateStr = availableDates[i];
      final suffix = availableDates.length > 1
          ? ' (Visit ${i + 1}/${availableDates.length})'
          : '';
      final bookingId = await _firestoreService.createBooking(
        providerId: providerId,
        serviceId: serviceId,
        title: '$title$suffix',
        price: price,
        location: location,
        description: seriesId != null ? '$description\nRecurring Series: $seriesId' : description,
        serviceImage: serviceImage,
        scheduledDate: dateStr,
        scheduledTime: scheduledTime,
        frequency: frequency,
      );
      primaryId ??= bookingId;
      count++;
    }

    return (primaryBookingId: primaryId ?? '', scheduledCount: count);
  }

  /// Checks out all items in [CartService] together with optional bundle/promo/wallet discounts
  /// and records each booking + paid transaction atomically per item.
  Future<int> checkoutCart({
    required CartService cart,
    required String paymentMethod,
    required String senderAccount,
    String? promoCode,
    bool useWalletCredit = false,
  }) async {
    if (_checkoutInFlight) {
      throw Exception('Checkout is already in progress. Please wait.');
    }
    final user = _firebaseAuth.currentUser;
    if (user == null) throw Exception('Please sign in to checkout cart.');
    if (cart.isEmpty) throw Exception('Your service cart is empty.');
    if (cart.items.length > 100) {
      throw Exception('Maximum 100 services can be checked out in a single batch.');
    }

    _checkoutInFlight = true;
    try {
      return await _executeCheckoutCart(
        user: user,
        cart: cart,
        paymentMethod: paymentMethod,
        senderAccount: senderAccount,
        promoCode: promoCode,
        useWalletCredit: useWalletCredit,
      );
    } finally {
      _checkoutInFlight = false;
    }
  }

  Future<int> _executeCheckoutCart({
    required User user,
    required CartService cart,
    required String paymentMethod,
    required String senderAccount,
    String? promoCode,
    bool useWalletCredit = false,
  }) async {

    final totalAfterBundle = cart.payableSubtotal;
    final promoRes = (promoCode != null && promoCode.trim().isNotEmpty)
        ? await PromoWalletService(firestore: _firestore, auth: _firebaseAuth)
            .resolvePromoForCheckout(rawCode: promoCode, grossAmount: totalAfterBundle)
        : (
            discountAmount: 0.0,
            code: '',
            message: '',
            isValid: false,
            firstOrderOnly: false,
          );

    final afterPromo = (totalAfterBundle - promoRes.discountAmount).clamp(0.0, double.infinity);
    double walletRemaining = 0.0;
    if (useWalletCredit && afterPromo > 0) {
      final wallet = await PromoWalletService(
        firestore: _firestore,
        auth: _firebaseAuth,
      ).getWalletState();
      walletRemaining = wallet.walletBalance > afterPromo
          ? afterPromo
          : wallet.walletBalance;
    }

    // 1. Pre-flight check: verify promo, non-self booking, active service price/owner, and slot availability across ALL cart items
    if (promoRes.isValid) {
      final priorBookings = await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .limit(50)
          .get();
      final redeemCheck = AppValidators.canRedeemPromoCode(
        rawCode: promoRes.code,
        userBookings: priorBookings.docs.map(
          (d) => (
            promoCode: d.data()['promoCode']?.toString(),
            status: (d.data()['bookingStatus'] ?? 'Pending').toString(),
          ),
        ),
      );
      if (!redeemCheck.allowed) {
        throw Exception(redeemCheck.reason ?? 'Promo code cannot be applied.');
      }
      if (promoRes.firstOrderOnly &&
          priorBookings.docs.any((d) {
            final st = (d.data()['bookingStatus'] ?? '').toString().trim().toLowerCase();
            return st == 'active' || st == 'confirmed' || st == 'completed';
          })) {
        throw Exception('${promoRes.code} is only valid on your first paid booking.');
      }
    }

    final verifiedMeta = <({
      String providerId,
      String price,
      double baseNumeric,
      double freqDiscount,
      double netBeforeBundle,
    })>[];
    for (final item in cart.items) {
      final svcSnap = await _firestore
          .collection(FirestoreService.servicesCollection)
          .doc(item.serviceId)
          .get();
      if (!svcSnap.exists || svcSnap.data() == null) {
        throw Exception('Service "${item.title}" no longer exists.');
      }
      final svcData = svcSnap.data()!;
      if (svcData['is_active'] != true) {
        throw Exception('Service "${item.title}" is currently inactive.');
      }
      final verifiedProviderId = svcData['provider_id']?.toString() ?? item.providerId;
      if (verifiedProviderId == user.uid) {
        throw Exception('You cannot book your own service ("${item.title}").');
      }
      final taken = await _firestoreService.isTimeSlotTaken(
        item.serviceId,
        item.scheduledDate,
        item.scheduledTime,
      );
      if (taken) {
        throw Exception(
          'Slot ${item.scheduledDate} ${item.scheduledTime} for "${item.title}" is no longer available.',
        );
      }
      final baseNum = AppValidators.extractNumericPrice(svcData['price']?.toString() ?? item.unitPrice);
      final liveFreqDisc = AppValidators.calculateFrequencyDiscount(
        frequency: item.frequency,
        grossAmount: baseNum,
      );
      verifiedMeta.add((
        providerId: verifiedProviderId,
        price: svcData['price']?.toString() ?? item.unitPrice,
        baseNumeric: baseNum,
        freqDiscount: liveFreqDisc,
        netBeforeBundle: (baseNum - liveFreqDisc) < 0 ? 0.0 : (baseNum - liveFreqDisc),
      ));
    }

    final liveTotalAfterFreq = verifiedMeta.fold<double>(0.0, (s, m) => s + m.netBeforeBundle);
    final totalBundlePool = verifiedMeta.length > 1 ? (liveTotalAfterFreq * 0.05).roundToDouble() : 0.0;
    final livePayableSubtotal = (liveTotalAfterFreq - totalBundlePool) < 0 ? 0.0 : (liveTotalAfterFreq - totalBundlePool);

    final livePromoRes = (promoCode != null && promoCode.trim().isNotEmpty)
        ? await PromoWalletService(firestore: _firestore, auth: _firebaseAuth)
            .resolvePromoForCheckout(rawCode: promoCode, grossAmount: livePayableSubtotal)
        : (
            discountAmount: 0.0,
            code: '',
            message: '',
            isValid: false,
            firstOrderOnly: false,
          );
    double bundleRemaining = totalBundlePool;
    double promoRemaining = livePromoRes.isValid ? livePromoRes.discountAmount : 0.0;
    final liveAfterPromo = (livePayableSubtotal - promoRemaining).clamp(0.0, double.infinity);
    if (useWalletCredit && liveAfterPromo < walletRemaining) {
      walletRemaining = liveAfterPromo;
    }

    final adminUid = await _firestoreService.getAdminUid();
    final bundleId = 'CART-${DateTime.now().millisecondsSinceEpoch}';

    // Phase A: Atomic WriteBatch reserving ALL bookings (Pending) + slot locks together
    final bookingBatch = _firestore.batch();
    final createdRefs = <({
      DocumentReference<Map<String, dynamic>> bookingRef,
      DocumentReference<Map<String, dynamic>> slotRef,
      String providerId,
    })>[];

    for (var i = 0; i < cart.items.length; i++) {
      final item = cart.items[i];
      final meta = verifiedMeta[i];
      final bookingRef = _firestore.collection('bookings').doc();
      final slotId = '${item.serviceId}_${item.scheduledDate}_${item.scheduledTime}'
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final slotRef = _firestore
          .collection(FirestoreService.bookedSlotsCollection)
          .doc(slotId);

      bookingBatch.set(bookingRef, {
        'userId': user.uid,
        'providerId': meta.providerId,
        'serviceId': item.serviceId,
        'title': '${item.title} [Bundle]',
        'price': meta.price,
        'frequency': item.frequency,
        if (meta.freqDiscount > 0) 'frequencyDiscount': meta.freqDiscount,
        'location': item.location,
        'description': '${item.description}\nCart Bundle: $bundleId',
        'bookingStatus': 'Pending',
        'serviceImage': item.serviceImage,
        'scheduledDate': item.scheduledDate,
        'scheduledTime': item.scheduledTime,
        'timestamp': FieldValue.serverTimestamp(),
      });

      bookingBatch.set(slotRef, {
        'serviceId': item.serviceId,
        'bookingId': bookingRef.id,
        'userId': user.uid,
        'providerId': meta.providerId,
        'scheduledDate': item.scheduledDate,
        'scheduledTime': item.scheduledTime,
      });

      createdRefs.add((
        bookingRef: bookingRef,
        slotRef: slotRef,
        providerId: meta.providerId,
      ));
    }

    await bookingBatch.commit();

    // Phase B: Atomic WriteBatch settling payments, transactions, admin commissions & single wallet debit
    try {
      final paymentBatch = _firestore.batch();
      double totalWalletDebited = 0.0;

      for (var i = 0; i < cart.items.length; i++) {
        final item = cart.items[i];
        final meta = verifiedMeta[i];
        final createdEntry = createdRefs[i];
        final bookingId = createdEntry.bookingRef.id;
        final itemNetBeforeExtras = meta.netBeforeBundle;
        double bundleShare = 0.0;
        if (bundleRemaining > 0) {
          bundleShare = i == cart.items.length - 1
              ? bundleRemaining
              : (itemNetBeforeExtras * 0.05).roundToDouble();
          if (bundleShare > bundleRemaining) bundleShare = bundleRemaining;
          if (bundleShare > itemNetBeforeExtras) bundleShare = itemNetBeforeExtras;
          bundleRemaining -= bundleShare;
        }
        final totalItemFreqAndBundle = meta.freqDiscount + bundleShare;
        final afterBundle = (itemNetBeforeExtras - bundleShare).clamp(0.0, double.infinity);
        final promoShare = promoRemaining > afterBundle ? afterBundle : promoRemaining;
        promoRemaining -= promoShare;
        final itemAfterPromo = (afterBundle - promoShare).clamp(0.0, double.infinity);
        final walletShare =
            walletRemaining > itemAfterPromo ? itemAfterPromo : walletRemaining;
        walletRemaining -= walletShare;
        totalWalletDebited += walletShare;
        final finalPaid = (itemAfterPromo - walletShare).clamp(0.0, double.infinity);
        final txRef = '$bundleId-${i + 1}';
        final startOtp = JobLifecycleService.generateStartOtp();

        paymentBatch.update(createdEntry.bookingRef, {
          'bookingStatus': 'Active',
          'paymentStatus': 'Paid',
          'paymentMethod': paymentMethod,
          'startOtp': startOtp,
          'jobStage': 'Confirmed',
          'transactionRef': txRef,
          'senderAccount': senderAccount.trim(),
          if (totalItemFreqAndBundle > 0) 'frequencyDiscount': totalItemFreqAndBundle,
          if (promoShare > 0) 'discountAmount': promoShare,
          if (walletShare > 0) 'walletDiscount': walletShare,
          if (livePromoRes.isValid && promoShare > 0) 'promoCode': livePromoRes.code,
          'paidAt': FieldValue.serverTimestamp(),
        });

        final split = AppValidators.calculateCommissionSplit(finalPaid);
        final cleanAmt = finalPaid.toStringAsFixed(0);
        final txDoc = _firestore.collection('transactions').doc();
        paymentBatch.set(txDoc, {
          'title': '${item.title} ($paymentMethod Bundle)',
          'amount': cleanAmt,
          'grossAmount': split.gross,
          'platformFee': split.adminFee,
          'providerEarning': split.providerNet,
          'commissionRate': AppValidators.platformCommissionRate,
          'adminUid': adminUid,
          'status': 'Completed',
          'userId': user.uid,
          'providerId': createdEntry.providerId,
          'bookingId': bookingId,
          'paymentMethod': paymentMethod,
          'transactionRef': txRef,
          'timestamp': FieldValue.serverTimestamp(),
        });

        if (split.adminFee > 0) {
          final commDoc = _firestore.collection('admin_commissions').doc(bookingId);
          paymentBatch.set(commDoc, {
            'bookingId': bookingId,
            'customerId': user.uid,
            'providerId': createdEntry.providerId,
            'adminUid': adminUid,
            'serviceTitle': item.title,
            'grossAmount': split.gross,
            'platformFee': split.adminFee,
            'providerEarning': split.providerNet,
            'commissionRate': AppValidators.platformCommissionRate,
            'transactionRef': txRef,
            'status': 'Credited',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      double reservedWallet = 0.0;
      if (totalWalletDebited > 0) {
        final userRef = _firestore.collection('users').doc(user.uid);
        reservedWallet = await _firestore.runTransaction<double>((tx) async {
          final uSnap = await tx.get(userRef);
          final liveBal = double.tryParse((uSnap.data()?['walletBalance'] ?? 0).toString()) ?? 0.0;
          if (liveBal + 0.01 < totalWalletDebited) {
            throw Exception(
              'Insufficient Wallet balance (PKR ${liveBal.toStringAsFixed(0)} available).',
            );
          }
          tx.update(userRef, {
            'walletBalance': (liveBal - totalWalletDebited).clamp(0.0, double.infinity),
          });
          return totalWalletDebited;
        });
      }

      try {
        await paymentBatch.commit();
      } catch (commitErr) {
        if (reservedWallet > 0) {
          await _firestore.collection('users').doc(user.uid).update({
            'walletBalance': FieldValue.increment(reservedWallet),
          }).catchError((_) {});
        }
        rethrow;
      }
    } catch (e) {
      // Roll back uncommitted pending bookings and reserved slots so the cart remains intact
      try {
        final rollbackBatch = _firestore.batch();
        for (final ref in createdRefs) {
          rollbackBatch.delete(ref.bookingRef);
          rollbackBatch.delete(ref.slotRef);
        }
        await rollbackBatch.commit();
      } catch (_) {}
      rethrow;
    }

    for (var i = 0; i < cart.items.length; i++) {
      final item = cart.items[i];
      final providerId = createdRefs[i].providerId;
      if (providerId.trim().isNotEmpty) {
        try {
          await _firestoreService.sendNotification(
            providerId,
            'New Paid Bundle Booking!',
            'A customer booked "${item.title}" for ${item.scheduledDate} at ${item.scheduledTime}.',
            'booking',
            {'bookingId': createdRefs[i].bookingRef.id, 'serviceId': item.serviceId},
          );
        } catch (_) {}
      }
    }

    await cart.clear();
    return createdRefs.length;
  }
}

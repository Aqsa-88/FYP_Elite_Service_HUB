import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/validators.dart';
import 'firestore_service.dart';

/// Handles live 5-stage job progress, arrival OTP verification,
/// transparent extra-parts quote approvals, and 7-day warranty reworks.
class JobLifecycleService {
  JobLifecycleService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirestoreService? firestoreService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _firestoreService = firestoreService ?? FirestoreService();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService;

  static const List<String> stages = [
    'Requested',
    'Confirmed',
    'On The Way',
    'In Progress',
    'Completed',
  ];

  /// Maps either explicit `jobStage` or legacy `bookingStatus` into one of the 5 stages.
  static String resolveJobStage(Map<String, dynamic> booking) {
    final status = (booking['bookingStatus'] ?? 'Pending').toString().trim();
    final lowerStatus = status.toLowerCase();
    if (lowerStatus == 'cancelled') return 'Cancelled';
    if (lowerStatus == 'completed') return 'Completed';

    final rawStage = (booking['jobStage'] ?? '').toString().trim();
    if (rawStage.isNotEmpty && stages.contains(rawStage)) {
      return rawStage;
    }

    if (lowerStatus == 'confirmed' || lowerStatus == 'active') {
      return 'Confirmed';
    }
    return 'Requested';
  }

  static int stageIndex(String stage) => stages.indexOf(stage);

  static String generateStartOtp([Random? rng]) {
    final random = rng ?? Random();
    return (1000 + random.nextInt(9000)).toString();
  }

  static bool isOtpMatch(String expected, String entered) {
    final cleanExpected = expected.trim();
    final cleanEntered = entered.trim();
    return cleanExpected.length == 4 && cleanExpected == cleanEntered;
  }

  /// Returns remaining warranty days (0..7) for a Completed booking.
  static int warrantyDaysRemaining(Map<String, dynamic> booking, {DateTime? now}) {
    final status = (booking['bookingStatus'] ?? '').toString().trim().toLowerCase();
    if (status != 'completed') return 0;

    DateTime? expiresAt;
    final rawExpiry = booking['warrantyExpiresAt'];
    if (rawExpiry is Timestamp) {
      expiresAt = rawExpiry.toDate();
    } else if (rawExpiry is String) {
      expiresAt = DateTime.tryParse(rawExpiry);
    }

    if (expiresAt == null) {
      final rawCompleted = booking['completedAt'] ?? booking['timestamp'];
      if (rawCompleted is Timestamp) {
        expiresAt = rawCompleted.toDate().add(const Duration(days: 7));
      } else if (rawCompleted is String) {
        expiresAt = DateTime.tryParse(rawCompleted)?.add(const Duration(days: 7));
      }
    }
    if (expiresAt == null) return 0;

    final current = now ?? DateTime.now();
    final diffHours = expiresAt.difference(current).inHours;
    if (diffHours <= 0) return 0;
    return ((diffHours + 23) ~/ 24).clamp(1, 7);
  }

  /// Confirms booking or updates stage to 'On The Way', generating a 4-digit Start OTP if needed.
  Future<void> advanceStage({
    required String bookingId,
    required String newStage,
    String? newBookingStatus,
  }) async {
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) {
      throw Exception('Booking not found.');
    }
    final data = snap.data()!;
    final existingOtp = (data['startOtp'] ?? '').toString().trim();
    final otp = existingOtp.length == 4 ? existingOtp : generateStartOtp();

    final updates = <String, dynamic>{
      'jobStage': newStage,
      'startOtp': otp,
      if (newBookingStatus != null) 'bookingStatus': newBookingStatus,
    };
    await docRef.update(updates);

    final customerId = data['userId']?.toString() ?? '';
    final title = data['title']?.toString() ?? 'Service';
    if (customerId.isNotEmpty) {
      final msg = newStage == 'On The Way'
          ? 'Your provider is on the way for "$title". Share Arrival OTP: $otp when they arrive.'
          : 'Your booking for "$title" is now $newStage. Arrival OTP: $otp.';
      await _firestoreService.sendNotification(
        customerId,
        'Live Status: $newStage',
        msg,
        'booking',
        {'bookingId': bookingId},
      );
    }
  }

  /// Verifies the Customer's 4-digit OTP before starting the work.
  Future<void> verifyOtpAndStartJob({
    required String bookingId,
    required String enteredOtp,
  }) async {
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) {
      throw Exception('Booking not found.');
    }
    final data = snap.data()!;
    final expectedOtp = (data['startOtp'] ?? '').toString().trim();

    // Support legacy bookings that became Active before OTP existed
    if (expectedOtp.length == 4 && !isOtpMatch(expectedOtp, enteredOtp)) {
      throw Exception('Invalid 4-digit OTP. Ask the customer for the Arrival PIN.');
    }

    await docRef.update({
      'jobStage': 'In Progress',
      'otpVerified': true,
    });

    final customerId = data['userId']?.toString() ?? '';
    final title = data['title']?.toString() ?? 'Service';
    if (customerId.isNotEmpty) {
      await _firestoreService.sendNotification(
        customerId,
        'Work Started',
        'OTP verified! Provider has started work on "$title".',
        'booking',
        {'bookingId': bookingId},
      );
    }
  }

  /// Validates that Arrival OTP was verified and no Extra-Parts quote is pending before job completion.
  static void validateCanCompleteJob(Map<String, dynamic> booking) {
    final status = (booking['bookingStatus'] ?? '').toString().trim().toLowerCase();
    if (status != 'confirmed' && status != 'active') {
      throw Exception('Only active or confirmed bookings can be marked completed.');
    }
    final expectedOtp = (booking['startOtp'] ?? '').toString().trim();
    if (expectedOtp.length == 4 && booking['otpVerified'] != true) {
      throw Exception('Verify the Customer Arrival OTP before marking this job completed.');
    }
    if ((booking['extraQuoteStatus'] ?? '').toString().trim() == 'Pending') {
      throw Exception('Wait for the customer to approve or reject your extra-parts quote first.');
    }
  }

  /// Validates warranty eligibility and prevents duplicate free rework claims.
  static void validateWarrantyClaim(Map<String, dynamic> booking, {DateTime? now}) {
    if (booking['reworkClaimed'] == true) {
      throw Exception('A 7-day warranty rework request was already claimed for this booking.');
    }
    if (warrantyDaysRemaining(booking, now: now) <= 0) {
      throw Exception('The 7-day service warranty for this booking has expired.');
    }
  }

  /// Returns true when the booking is paid, active, or Cash-on-Service eligible for completion.
  static bool isBookingPaidOrCod(Map<String, dynamic> booking) {
    final status = (booking['bookingStatus'] ?? '').toString().trim().toLowerCase();
    final payStatus = (booking['paymentStatus'] ?? '').toString().trim().toLowerCase();
    final payMethod = (booking['paymentMethod'] ?? '').toString().trim().toLowerCase();
    return payStatus == 'paid' ||
        payStatus.contains('cash') ||
        payMethod == 'cash on service' ||
        status == 'active';
  }

  /// Marks a booking Completed, settles pending Cash-on-Service commissions, and activates 7-day warranty.
  Future<void> completeJobWithWarranty(String bookingId) async {
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) {
      throw Exception('Booking not found.');
    }
    final data = snap.data()!;
    validateCanCompleteJob(data);
    if (!isBookingPaidOrCod(data)) {
      throw Exception('Customer must complete payment or select Cash on Service before marking completed.');
    }
    final expiresAt = DateTime.now().add(const Duration(days: 7));
    final isCashOnService =
        (data['paymentMethod'] ?? '').toString().trim().toLowerCase() == 'cash on service';
    final alreadyPaid =
        (data['paymentStatus'] ?? '').toString().trim().toLowerCase() == 'paid';

    final batch = _firestore.batch();
    batch.update(docRef, {
      'bookingStatus': 'Completed',
      'jobStage': 'Completed',
      'completedAt': FieldValue.serverTimestamp(),
      'warrantyExpiresAt': Timestamp.fromDate(expiresAt),
      if (isCashOnService && !alreadyPaid) 'paymentStatus': 'Paid',
      if (isCashOnService && !alreadyPaid) 'paidAt': FieldValue.serverTimestamp(),
    });

    if (isCashOnService) {
      final txSnap = await _firestore
          .collection('transactions')
          .where('bookingId', isEqualTo: bookingId)
          .limit(10)
          .get();
      for (final txDoc in txSnap.docs) {
        final txData = txDoc.data();
        final st = (txData['status'] ?? '').toString().trim().toLowerCase();
        if (st == 'pending') {
          batch.update(txDoc.reference, {'status': 'Completed'});
          final gross = double.tryParse((txData['grossAmount'] ?? 0).toString()) ?? 0.0;
          final split = AppValidators.calculateCommissionSplit(gross);
          if (split.adminFee > 0) {
            final isExtraTx = (txData['transactionRef'] ?? '').toString().startsWith('EXTRA-');
            final commDocId = isExtraTx ? '${bookingId}_extra' : bookingId;
            batch.set(_firestore.collection('admin_commissions').doc(commDocId), {
              'bookingId': bookingId,
              'serviceTitle': txData['title']?.toString() ?? data['title']?.toString() ?? 'Service',
              'customerId': data['userId']?.toString() ?? '',
              'providerId': data['providerId']?.toString() ?? '',
              'adminUid': txData['adminUid'] ?? await _firestoreService.getAdminUid() ?? 'default',
              'grossAmount': split.gross,
              'commissionRate': AppValidators.platformCommissionRate,
              'platformFee': split.adminFee,
              'providerEarning': split.providerNet,
              'paymentMethod': 'Cash on Service',
              if (txData['transactionRef'] != null) 'transactionRef': txData['transactionRef'],
              'status': 'Credited',
              'createdAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        }
      }
    }

    await batch.commit();

    final customerId = data['userId']?.toString() ?? '';
    final title = data['title']?.toString() ?? 'Service';
    if (customerId.isNotEmpty) {
      await _firestoreService.sendNotification(
        customerId,
        'Service Completed + 7-Day Warranty',
        '"$title" is completed with a 7-day service warranty. Leave feedback or claim free rework anytime within 7 days.',
        'booking',
        {'bookingId': bookingId},
      );
    }
  }

  /// Provider sends an upfront itemized quote for spare parts / extra work (no surprise bills).
  Future<void> sendExtraPartsQuote({
    required String bookingId,
    required String note,
    required double amount,
  }) async {
    if (note.trim().isEmpty || amount <= 0) {
      throw Exception('Enter valid part description and amount.');
    }
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) throw Exception('Booking not found.');
    final data = snap.data()!;
    final existingQuote = (data['extraQuoteStatus'] ?? '').toString().trim().toLowerCase();
    if (existingQuote == 'pending' || existingQuote == 'approved') {
      throw Exception('An extra-parts quote ($existingQuote) already exists on this booking.');
    }

    await docRef.update({
      'extraQuoteNote': note.trim(),
      'extraQuoteAmount': amount.round(),
      'extraQuoteStatus': 'Pending',
    });

    final customerId = data['userId']?.toString() ?? '';
    final title = data['title']?.toString() ?? 'Service';
    if (customerId.isNotEmpty) {
      await _firestoreService.sendNotification(
        customerId,
        'Extra Parts Approval Needed',
        'Provider requested PKR ${amount.toStringAsFixed(0)} for "$note" on "$title". Review & approve in Active Bookings.',
        'booking',
        {'bookingId': bookingId},
      );
    }
  }

  /// Customer approves or rejects extra-parts quote; approved amounts settle atomically into 90/10 ledger.
  Future<void> respondToExtraQuote({
    required String bookingId,
    required bool approved,
  }) async {
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final preSnap = await docRef.get();
    if (!preSnap.exists || preSnap.data() == null) throw Exception('Booking not found.');
    final preData = preSnap.data()!;
    final customerIdPre = preData['userId']?.toString() ?? (_auth.currentUser?.uid ?? '');
    final providerIdPre = preData['providerId']?.toString() ?? '';
    final extraAmtPre = double.tryParse((preData['extraQuoteAmount'] ?? 0).toString()) ?? 0.0;
    final adminUid = (approved && extraAmtPre > 0 && customerIdPre.isNotEmpty && providerIdPre.isNotEmpty)
        ? await _firestoreService.getAdminUid()
        : null;

    final txDoc = _firestore.collection('transactions').doc();
    final commDoc = _firestore.collection('admin_commissions').doc('${bookingId}_extra');

    final notifyInfo = await _firestore.runTransaction<({String status, String providerId, String title, String note, double extraAmt, bool settleNow})>((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) throw Exception('Booking not found.');
      final data = snap.data()!;
      final currentQuoteStatus = (data['extraQuoteStatus'] ?? '').toString().trim().toLowerCase();
      if (currentQuoteStatus == 'approved' || currentQuoteStatus == 'rejected') {
        throw Exception('Extra parts quote was already $currentQuoteStatus.');
      }

      final status = approved ? 'Approved' : 'Rejected';
      final extraAmt = double.tryParse((data['extraQuoteAmount'] ?? 0).toString()) ?? 0.0;
      final customerId = data['userId']?.toString() ?? (_auth.currentUser?.uid ?? '');
      final providerId = data['providerId']?.toString() ?? '';
      final note = data['extraQuoteNote']?.toString() ?? 'Extra Parts';
      final title = data['title']?.toString() ?? 'Service';
      final payMethodStr = (data['paymentMethod'] ?? 'Approved Extra').toString();
      final isCashOnService = payMethodStr.trim().toLowerCase() == 'cash on service';
      final isCodAlreadyCompleted = (data['bookingStatus'] ?? '').toString().trim().toLowerCase() == 'completed';
      final settleNow = !isCashOnService || isCodAlreadyCompleted;

      tx.update(docRef, {'extraQuoteStatus': status});

      if (approved && extraAmt > 0 && customerId.isNotEmpty && providerId.isNotEmpty) {
        final split = AppValidators.calculateCommissionSplit(extraAmt);
        tx.set(txDoc, {
          'title': '$title (Approved Extra: $note)',
          'amount': split.gross.toStringAsFixed(0),
          'grossAmount': split.gross,
          'platformFee': split.adminFee,
          'providerEarning': split.providerNet,
          'commissionRate': AppValidators.platformCommissionRate,
          'adminUid': adminUid,
          'status': settleNow ? 'Completed' : 'Pending',
          'userId': customerId,
          'providerId': providerId,
          'bookingId': bookingId,
          'paymentMethod': payMethodStr,
          'transactionRef': 'EXTRA-$bookingId',
          'timestamp': FieldValue.serverTimestamp(),
        });

        if (split.adminFee > 0 && settleNow) {
          tx.set(commDoc, {
            'bookingId': bookingId,
            'serviceTitle': '$title (Extra: $note)',
            'customerId': customerId,
            'providerId': providerId,
            'adminUid': adminUid ?? 'default',
            'grossAmount': split.gross,
            'commissionRate': AppValidators.platformCommissionRate,
            'platformFee': split.adminFee,
            'providerEarning': split.providerNet,
            'paymentMethod': payMethodStr,
            'transactionRef': 'EXTRA-$bookingId',
            'status': 'Credited',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      return (status: status, providerId: providerId, title: title, note: note, extraAmt: extraAmt, settleNow: settleNow);
    });

    final status = notifyInfo.status;
    final providerId = notifyInfo.providerId;
    final note = notifyInfo.note;
    final extraAmt = notifyInfo.extraAmt;

    if (providerId.isNotEmpty) {
      await _firestoreService.sendNotification(
        providerId,
        'Extra Quote $status',
        'Customer $status your quote for "$note"${approved && extraAmt > 0 ? ' (PKR ${extraAmt.toStringAsFixed(0)} ${notifyInfo.settleNow ? 'settled' : 'added to Cash Due'})' : ''}.',
        'booking',
        {'bookingId': bookingId},
      );
    }
  }

  /// Customer claims free rework under active 7-day warranty.
  Future<void> claimWarrantyRework({
    required Map<String, dynamic> booking,
    required String issueNote,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in.');
    validateWarrantyClaim(booking);
    final bookingId = booking['id']?.toString() ?? '';
    if (bookingId.isEmpty) throw Exception('Invalid booking.');

    final rawTitle = (booking['title'] ?? 'Service').toString().trim();
    const prefix = '[7-DAY WARRANTY REWORK] ';
    final maxTitleLen = 200 - prefix.length;
    final boundedTitle = rawTitle.length > maxTitleLen
        ? rawTitle.substring(0, maxTitleLen)
        : rawTitle;

    await _firestoreService.submitComplaint(
      bookingId: bookingId,
      subject: '$prefix$boundedTitle',
      reason: issueNote.trim(),
      providerId: booking['providerId']?.toString() ?? '',
      serviceTitle: rawTitle,
      isWarrantyRework: true,
    );

    await _firestore.collection('bookings').doc(bookingId).update({
      'reworkClaimed': true,
    });
  }
}

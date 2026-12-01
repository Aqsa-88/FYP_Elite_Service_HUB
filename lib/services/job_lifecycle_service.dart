import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

  /// Marks a booking Completed and activates a 7-day free rework warranty.
  Future<void> completeJobWithWarranty(String bookingId) async {
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) {
      throw Exception('Booking not found.');
    }
    validateCanCompleteJob(snap.data()!);
    final expiresAt = DateTime.now().add(const Duration(days: 7));

    await docRef.update({
      'bookingStatus': 'Completed',
      'jobStage': 'Completed',
      'completedAt': FieldValue.serverTimestamp(),
      'warrantyExpiresAt': Timestamp.fromDate(expiresAt),
    });

    if (snap.exists && snap.data() != null) {
      final data = snap.data()!;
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

  /// Customer approves or rejects extra-parts quote before any extra charge applies.
  Future<void> respondToExtraQuote({
    required String bookingId,
    required bool approved,
  }) async {
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) throw Exception('Booking not found.');
    final data = snap.data()!;

    final status = approved ? 'Approved' : 'Rejected';
    await docRef.update({'extraQuoteStatus': status});

    final providerId = data['providerId']?.toString() ?? '';
    final note = data['extraQuoteNote']?.toString() ?? 'Extra Parts';
    if (providerId.isNotEmpty) {
      await _firestoreService.sendNotification(
        providerId,
        'Extra Quote $status',
        'Customer $status your quote for "$note".',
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

    await _firestore.collection('bookings').doc(bookingId).update({
      'reworkClaimed': true,
    });

    await _firestoreService.submitComplaint(
      bookingId: bookingId,
      subject: '[7-DAY WARRANTY REWORK] ${booking['title'] ?? 'Service'}',
      reason: issueNote.trim(),
      providerId: booking['providerId']?.toString() ?? '',
      serviceTitle: booking['title']?.toString() ?? '',
    );
  }
}

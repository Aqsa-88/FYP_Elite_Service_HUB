import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elite_services_hub/constants/app_categories.dart';
import 'package:elite_services_hub/models/complaint.dart';
import 'package:elite_services_hub/models/feedback.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/SignupPage.dart';
import 'package:elite_services_hub/utils/image_utils.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  group('AppCategories', () {
    test('normalizes legacy category names consistently', () {
      expect(AppCategories.normalize('Photographer'), 'Photography');
      expect(AppCategories.normalize('cafe & restaurants'), 'Cafe & Restaurants');
      expect(AppCategories.normalize('Car Rental'), 'Car Rental');
    });

    test('matches filters accurately across casing and variants', () {
      expect(AppCategories.matches('Car Rental', 'All'), isTrue);
      expect(AppCategories.matches('Photographer', 'Photography'), isTrue);
      expect(AppCategories.matches('Visa Services', 'Real Estate'), isFalse);
    });
  });

  group('AppValidators', () {
    test('validates Luhn card numbers and rejects invalid ones', () {
      expect(AppValidators.isValidCardNumber('4532 0151 1283 0366'), isTrue);
      expect(AppValidators.isValidCardNumber('4532 0151 1283 0367'), isFalse);
      expect(AppValidators.isValidCardNumber('0000000000000000'), isFalse);
      expect(AppValidators.isValidCardNumber('12345'), isFalse);
    });

    test('validates MM/YY expiry against reference date', () {
      final ref = DateTime(2026, 6, 15);
      expect(AppValidators.isValidExpiry('06/26', now: ref), isTrue);
      expect(AppValidators.isValidExpiry('12/28', now: ref), isTrue);
      expect(AppValidators.isValidExpiry('05/26', now: ref), isFalse);
      expect(AppValidators.isValidExpiry('13/28', now: ref), isFalse);
      expect(AppValidators.isValidExpiry('2026', now: ref), isFalse);
    });

    test('extracts numeric price from formatted strings', () {
      expect(AppValidators.extractNumericPrice('15,000 / Per Day'), 15000.0);
      expect(AppValidators.extractNumericPrice('PKR 2500.50'), 2500.50);
      expect(AppValidators.extractNumericPrice('Free'), 0.0);
    });

    test('validates JazzCash wallet phones and emails', () {
      expect(AppValidators.isValidMobileWallet('0300-1234567'), isTrue);
      expect(AppValidators.isValidMobileWallet('03121234567'), isTrue);
      expect(AppValidators.isValidMobileWallet('0421234567'), isFalse);
      expect(AppValidators.isValidEmail('user@example.com'), isTrue);
      expect(AppValidators.isValidEmail('invalid-email'), isFalse);
    });

    test('excludes provider Ad Boost expenses from net earnings', () {
      final txs = [
        (
          title: 'AC Repair (Debit Card)',
          amount: '3000',
          userId: 'cust-1',
          providerId: 'prov-1',
          status: 'Completed',
        ),
        (
          title: 'Ad Boost (7 Days - Card): AC Repair',
          amount: '500',
          userId: 'prov-1',
          providerId: 'prov-1',
          status: 'Completed',
        ),
        (
          title: 'Cancelled Booking',
          amount: '2000',
          userId: 'cust-2',
          providerId: 'prov-1',
          status: 'Pending',
        ),
      ];
      expect(AppValidators.calculateProviderEarnings(txs, 'prov-1'), 3000.0);
    });

    test('enforces strong passwords, positive prices, valid accounts, and future hourly slots', () {
      expect(AppValidators.isStrongPassword('Pass1234'), isTrue);
      expect(AppValidators.isStrongPassword('1234567'), isFalse);
      expect(AppValidators.isStrongPassword('onlyletters'), isFalse);
      expect(AppValidators.isStrongPassword('12345678'), isFalse);

      expect(AppValidators.parsePositivePrice('2500'), 2500.0);
      expect(AppValidators.parsePositivePrice('PKR 1,500'), 1500.0);
      expect(AppValidators.parsePositivePrice('0'), isNull);
      expect(AppValidators.parsePositivePrice('-500'), isNull);
      expect(AppValidators.parsePositivePrice('abc'), isNull);
      expect(AppValidators.formatRawPriceAmount('PKR 1,500'), '1500');

      expect(AppValidators.isValidAccountNumber('PK36SCBL0000001123456702'), isTrue);
      expect(AppValidators.isValidAccountNumber('03001234567'), isTrue);
      expect(AppValidators.isValidAccountNumber('12345'), isFalse);

      expect(AppValidators.standardHourlySlots, contains('09:00 AM'));
      expect(AppValidators.standardHourlySlots, contains('05:00 PM'));
      final ref = DateTime(2026, 6, 15, 13, 30);
      final pastSlot = AppValidators.parseSlotDateTime(DateTime(2026, 6, 15), '10:00 AM')!;
      final futureSlot = AppValidators.parseSlotDateTime(DateTime(2026, 6, 15), '02:00 PM')!;
      expect(AppValidators.isFutureSlot(pastSlot, now: ref), isFalse);
      expect(AppValidators.isFutureSlot(futureSlot, now: ref), isTrue);
    });
  });

  group('ImageUtils', () {
    test('safely decodes valid Base64 and returns null on malformed inputs without throwing', () {
      final sampleBytes = [1, 2, 3, 4];
      final b64 = base64Encode(sampleBytes);
      expect(ImageUtils.tryDecodeBase64(b64), isNotNull);
      expect(ImageUtils.tryDecodeBase64('data:image/png;base64,$b64'), isNotNull);
      expect(ImageUtils.tryDecodeBase64('!!!not-valid-base64!!!'), isNull);
      expect(ImageUtils.tryDecodeBase64('https://example.com/photo.png'), isNull);
      expect(ImageUtils.safeImageProvider('!!!broken!!!'), isNull);
      expect(ImageUtils.safeImageProvider('https://example.com/photo.png'), isA<NetworkImage>());
    });

    testWidgets('ImageUtils.buildImage renders fallback widget when Base64 is corrupted', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ImageUtils.buildImage(
              'corrupted###base64',
              width: 80,
              height: 80,
              fallback: const Text('FallbackImg'),
            ),
          ),
        ),
      );
      expect(find.text('FallbackImg'), findsOneWidget);
    });
  });

  group('Models serialization', () {
    test('ServiceModel parses rejection reason and boost fields', () {
      final model = ServiceModel.fromJson({
        'id': 'svc-1',
        'title': 'Studio Shoot',
        'description': 'Full day',
        'price': '12000 / Per Event',
        'location': 'Lahore',
        'category_id': 'Photography',
        'provider_id': 'prov-1',
        'approved_status': 'Rejected',
        'rejection_reason': 'Image unclear',
        'is_featured': true,
        'boost_days': 15,
      });

      expect(model.id, 'svc-1');
      expect(model.rejectionReason, 'Image unclear');
      expect(model.isFeatured, isTrue);
      expect(model.boostDays, 15);
      expect(model.toJson()['is_featured'], isTrue);
    });

    test('ServiceModel boost expiry check detects active vs expired boosts', () {
      final now = DateTime(2026, 6, 15);
      final activeBoost = ServiceModel(
        id: 's1',
        title: 'Plumbing',
        description: 'Quick fix',
        price: '1000',
        location: 'Lahore',
        categoryId: 'Real Estate',
        providerId: 'p1',
        isFeatured: true,
        boostExpiresAt: DateTime(2026, 6, 20),
      );
      final expiredBoost = ServiceModel(
        id: 's2',
        title: 'Cleaning',
        description: 'Deep clean',
        price: '2000',
        location: 'Karachi',
        categoryId: 'House Rental',
        providerId: 'p2',
        isFeatured: true,
        boostExpiresAt: DateTime(2026, 6, 10),
      );
      final nonFeatured = ServiceModel(
        id: 's3',
        title: 'Taxi',
        description: 'Ride',
        price: '1500',
        location: 'Islamabad',
        categoryId: 'Car Rental',
        providerId: 'p3',
        isFeatured: false,
      );

      expect(activeBoost.isBoostActiveAt(now), isTrue);
      expect(expiredBoost.isBoostActiveAt(now), isFalse);
      expect(nonFeatured.isBoostActiveAt(now), isFalse);
    });

    test('Complaint and FeedbackModel parse JSON safely', () {
      final complaint = Complaint.fromJson({
        'subject': 'Late arrival',
        'booking_id': 'bk-9',
        'customer_id': 'cust-1',
        'provider_id': 'prov-2',
        'reason': 'Arrived 2 hours late',
        'status': 'Resolved',
        'admin_response': 'Partial credit issued',
      }, docId: 'cmp-1');

      expect(complaint.id, 'cmp-1');
      expect(complaint.status, 'Resolved');
      expect(complaint.adminResponse, 'Partial credit issued');

      final fb = FeedbackModel.fromJson({
        'rating': 4.0,
        'comment': 'Great work',
        'booking_id': 'bk-9',
        'service_id': 'svc-1',
        'provider_id': 'prov-2',
        'provider_reply': 'Thank you!',
      }, docId: 'fb-1');
      expect(fb.id, 'fb-1');
      expect(fb.providerReply, 'Thank you!');
    });

    test('TransactionModel preserves provider and booking IDs', () {
      final tx = TransactionModel(
        id: 'tx-1',
        title: 'Studio Shoot',
        amount: '12000',
        timestamp: DateTime(2026, 6, 1),
        status: 'Completed',
        userId: 'cust-1',
        providerId: 'prov-2',
        bookingId: 'bk-9',
      );
      final map = tx.toJson();
      expect(map['providerId'], 'prov-2');
      expect(map['bookingId'], 'bk-9');
    });
  });

  testWidgets('AnimatedButton renders label and handles tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnimatedButton(
            text: 'Confirm Booking',
            color: const Color(0xFF00675B),
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Confirm Booking'), findsOneWidget);
    await tester.tap(find.text('Confirm Booking'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('SignupPage validates empty fields cleanly without overflow', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignupPage()));
    await tester.pumpAndSettle();

    final signupBtn = find.widgetWithText(AnimatedButton, 'Sign Up');
    expect(signupBtn, findsOneWidget);
    await tester.ensureVisible(signupBtn);
    await tester.tap(signupBtn);
    await tester.pump();
    expect(find.text('Please fill all fields'), findsOneWidget);
  });
}

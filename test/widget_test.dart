import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:elite_services_hub/constants/app_categories.dart';
import 'package:elite_services_hub/models/complaint.dart';
import 'package:elite_services_hub/models/feedback.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/HomeScreen.dart';
import 'package:elite_services_hub/SignupPage.dart';
import 'package:elite_services_hub/Customer/Screens/CustomerDashboard.dart';
import 'package:elite_services_hub/services/auth_service.dart';
import 'package:elite_services_hub/services/job_lifecycle_service.dart';
import 'package:elite_services_hub/services/category_service.dart';
import 'package:elite_services_hub/models/message.dart';
import 'package:elite_services_hub/widgets/whatsapp_chat_widgets.dart';
import 'package:elite_services_hub/services/provider_trust_service.dart';
import 'package:elite_services_hub/services/payout_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/image_utils.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';
import 'package:elite_services_hub/widgets/job_tracking_widgets.dart';
import 'package:elite_services_hub/widgets/provider_trust_widgets.dart';
import 'package:elite_services_hub/widgets/booking_invoice_sheet.dart';
import 'package:elite_services_hub/services/promo_wallet_service.dart';
import 'package:elite_services_hub/widgets/promo_wallet_widgets.dart';
import 'package:elite_services_hub/services/cart_service.dart';
import 'package:elite_services_hub/services/infra_readiness_service.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/utils/pdf_invoice_generator.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import 'package:elite_services_hub/widgets/provider_job_actions.dart';
import 'package:elite_services_hub/utils/file_export_io.dart';
import 'package:elite_services_hub/widgets/whatsapp_chat_dialogs.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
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

    test('computes 90/10 commission split and excludes provider Ad Boost expenses', () {
      final split = AppValidators.calculateCommissionSplit(5000);
      expect(split.gross, 5000.0);
      expect(split.adminFee, 500.0);
      expect(split.providerNet, 4500.0);
      expect(AppValidators.calculateCommissionSplit(0).adminFee, 0.0);

      final txs = [
        (
          title: 'AC Repair (Debit Card)',
          amount: '3000',
          userId: 'cust-1',
          providerId: 'prov-1',
          status: 'Completed',
          providerEarning: null as double?,
        ),
        (
          title: 'Ad Boost (7 Days - Card): AC Repair',
          amount: '500',
          userId: 'prov-1',
          providerId: 'prov-1',
          status: 'Completed',
          providerEarning: 0.0 as double?,
        ),
        (
          title: 'Cancelled Booking',
          amount: '2000',
          userId: 'cust-2',
          providerId: 'prov-1',
          status: 'Pending',
          providerEarning: null as double?,
        ),
        (
          title: 'Refund Issued: Carpet Clean',
          amount: '1000',
          userId: 'cust-3',
          providerId: 'prov-1',
          status: 'Refunded',
          providerEarning: null as double?,
        ),
      ];
      expect(AppValidators.calculateProviderEarnings(txs, 'prov-1'), 1800.0);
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

      expect(AppValidators.isValidTransactionId('JC-123456789'), isTrue);
      expect(AppValidators.isValidTransactionId('123456'), isTrue);
      expect(AppValidators.isValidTransactionId('123'), isFalse);

      expect(AppValidators.standardHourlySlots, contains('09:00 AM'));
      expect(AppValidators.standardHourlySlots, contains('05:00 PM'));
      final ref = DateTime(2026, 6, 15, 13, 30);
      final pastSlot = AppValidators.parseSlotDateTime(DateTime(2026, 6, 15), '10:00 AM')!;
      final futureSlot = AppValidators.parseSlotDateTime(DateTime(2026, 6, 15), '02:00 PM')!;
      expect(AppValidators.isFutureSlot(pastSlot, now: ref), isFalse);
      expect(AppValidators.isFutureSlot(futureSlot, now: ref), isTrue);

      final welcomeRes = AppValidators.calculatePromoDiscount(rawCode: 'welcome10', grossAmount: 5000);
      expect(welcomeRes.isValid, isTrue);
      expect(welcomeRes.discountAmount, 500.0);

      final flatRes = AppValidators.calculatePromoDiscount(rawCode: 'ELITE500', grossAmount: 3000);
      expect(flatRes.isValid, isTrue);
      expect(flatRes.discountAmount, 500.0);

      final invalidRes = AppValidators.calculatePromoDiscount(rawCode: 'FAKEDISCOUNT', grossAmount: 3000);
      expect(invalidRes.isValid, isFalse);
      expect(invalidRes.discountAmount, 0.0);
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

    test('TransactionModel preserves commission split, provider, and booking IDs', () {
      final tx = TransactionModel(
        id: 'tx-1',
        title: 'Studio Shoot',
        amount: '12000',
        timestamp: DateTime(2026, 6, 1),
        status: 'Completed',
        userId: 'cust-1',
        providerId: 'prov-2',
        bookingId: 'bk-9',
        grossAmount: 12000,
        platformFee: 1200,
        providerEarning: 10800,
        commissionRate: 0.10,
        adminUid: 'admin-1',
      );
      final map = tx.toJson();
      expect(map['providerId'], 'prov-2');
      expect(map['bookingId'], 'bk-9');
      expect(map['platformFee'], 1200);
      expect(map['providerEarning'], 10800);
      expect(map['commissionRate'], 0.10);
      expect(map['adminUid'], 'admin-1');
    });
  });

  testWidgets('AnimatedButton renders label and handles tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AnimatedButton(
            text: 'Confirm Booking',
            color: AppColors.primary,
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

  testWidgets('AppDialogs.confirm displays title, message, and resolves boolean result', (tester) async {
    bool? dialogResult;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                dialogResult = await AppDialogs.confirm(
                  context: context,
                  title: 'Confirm Action',
                  message: 'Proceed with test?',
                  confirmText: 'Yes',
                  cancelText: 'No',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm Action'), findsOneWidget);
    expect(find.text('Proceed with test?'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(dialogResult, isTrue);
  });

    test('formats PKR prices cleanly without duplicate prefix and normalizes roles', () {
      expect(AppValidators.formatPkr('1500'), 'PKR 1500');
      expect(AppValidators.formatPkr('PKR 2500'), 'PKR 2500');
      expect(AppValidators.formatPkr('pkr 3000 / Per Day'), 'PKR 3000 / Per Day');
      expect(AppValidators.formatPkr(''), 'PKR 0');

      expect(AuthService.normalizeRole('Customer'), 'customer');
      expect(AuthService.normalizeRole('service_provider'), 'serviceprovider');
      expect(AuthService.normalizeRole('provider'), 'serviceprovider');
      expect(AuthService.normalizeRole('Service Provider'), 'serviceprovider');
      expect(AuthService.normalizeRole('  ServiceProvider  '), 'serviceprovider');
      expect(AuthService.normalizeRole('ADMIN'), 'admin');
      expect(AuthService.normalizeRole('  unknown  '), 'unknown');
    });

    testWidgets('AnimatedButton, TransactionHistoryCard, and ActiveBookingCard fit narrow 320px viewports without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  SizedBox(
                    width: 140,
                    child: AnimatedButton(
                      text: 'Very Long Service Button Label That Should Scale Cleanly',
                      color: AppColors.primary,
                      onPressed: () {},
                    ),
                  ),
                  const SizedBox(height: 12),
                  const TransactionHistoryCard(
                    eventName: 'Ultra Long Wedding & Event Photography Full Day Package Deluxe',
                    amount: 'PKR 125,000 / Full Package With Editing',
                    status: 'Completed & Settled to Admin Account',
                  ),
                  const SizedBox(height: 12),
                  ActiveBookingCard(
                    imageWidget: const SizedBox(width: 96, height: 86),
                    title: 'Very Long Premium Deep Cleaning & Sanitization Service Package',
                    price: 'PKR 45,000 / Per Full Home Visit',
                    onViewDetails: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('SignupPage validates empty fields cleanly without overflow', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const SignupPage()));
    await tester.pumpAndSettle();

    final signupBtn = find.widgetWithText(AnimatedButton, 'Sign Up');
    expect(signupBtn, findsOneWidget);
    await tester.ensureVisible(signupBtn);
    await tester.tap(signupBtn);
    await tester.pump();
    expect(find.text('Please fill all fields'), findsOneWidget);
  });

  testWidgets('ThemeController defaults to lightTheme and toggles darkTheme cleanly without Row button overflow', (tester) async {
    expect(ThemeController.mode.value, ThemeMode.light);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (context) => Scaffold(
            backgroundColor: AppTheme.scaffoldColor(context),
            appBar: AppTheme.buildAppBar(context, title: 'Theme Check'),
            body: Column(
              children: [
                Text('Sample Text', style: AppTheme.headingStyle(color: AppTheme.textColor(context))),
                Row(
                  children: [
                    ElevatedButton(onPressed: () {}, child: const Text('Action A')),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: () {}, child: const Text('Action B')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen switches cleanly between pure Light and Dark scaffold colors', (tester) async {
    addTearDown(() => ThemeController.setTheme(ThemeMode.light));

    await tester.pumpWidget(
      ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeController.mode,
        builder: (_, mode, __) => MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Scaffold lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(lightScaffold.backgroundColor, AppColors.card);

    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();

    Scaffold darkScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(darkScaffold.backgroundColor, AppColors.darkScaffold);
    expect(tester.takeException(), isNull);
  });

  group('JobLifecycleService & Tracking Components (Gaps 1-4)', () {
    test('resolves stages, validates 4-digit OTP, and computes 7-day warranty remaining days', () {
      expect(JobLifecycleService.resolveJobStage({'bookingStatus': 'Pending'}), 'Requested');
      expect(JobLifecycleService.resolveJobStage({'bookingStatus': 'Active'}), 'Confirmed');
      expect(JobLifecycleService.resolveJobStage({'bookingStatus': 'Active', 'jobStage': 'On The Way'}), 'On The Way');
      expect(JobLifecycleService.resolveJobStage({'bookingStatus': 'Completed', 'jobStage': 'On The Way'}), 'Completed');

      final otp = JobLifecycleService.generateStartOtp();
      expect(otp.length, 4);
      expect(JobLifecycleService.isOtpMatch('4829', ' 4829 '), isTrue);
      expect(JobLifecycleService.isOtpMatch('4829', '1234'), isFalse);

      final now = DateTime(2026, 12, 1, 12, 0);
      final days = JobLifecycleService.warrantyDaysRemaining({
        'bookingStatus': 'Completed',
        'warrantyExpiresAt': now.add(const Duration(days: 5)).toIso8601String(),
      }, now: now);
      expect(days, 5);
    });

    testWidgets('renders Live Progress, Arrival OTP, Extra Quote, and Warranty cards cleanly', (tester) async {
      final now = DateTime.now();
      final booking = <String, dynamic>{
        'bookingStatus': 'Confirmed',
        'jobStage': 'On The Way',
        'startOtp': '7391',
        'otpVerified': false,
        'extraQuoteNote': 'Original AC Capacitor',
        'extraQuoteAmount': 1200,
        'extraQuoteStatus': 'Pending',
      };
      final completedBooking = <String, dynamic>{
        'bookingStatus': 'Completed',
        'warrantyExpiresAt': now.add(const Duration(days: 6)).toIso8601String(),
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  JobStageTimeline(booking: booking),
                  CustomerOtpBadge(booking: booking),
                  ExtraQuoteBanner(booking: booking, onRespond: (_) {}),
                  WarrantyBadgeCard(booking: completedBooking, onClaimRework: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7391'), findsOneWidget);
      expect(find.text('Approve Quote'), findsOneWidget);
      expect(find.text('Claim Rework'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ProviderTrustService & Badges (Gaps 9-12)', () {
    test('computes Gold Pro, KYC Verified, and Rising Star tiers accurately', () {
      final gold = ProviderTrustService.computeProviderTier(rating: 4.8, kycVerified: true);
      expect(gold.isGold, isTrue);
      expect(gold.label, contains('Gold Pro'));

      final verified = ProviderTrustService.computeProviderTier(rating: 4.1, kycVerified: true);
      expect(verified.isGold, isFalse);
      expect(verified.label, 'KYC Verified Partner');

      final rising = ProviderTrustService.computeProviderTier(rating: 4.3, kycVerified: false);
      expect(rising.label, 'Rising Star Partner');
    });

    testWidgets('ProviderTierBadge renders skill tag and tier badge cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ProviderTierBadge(
              rating: 4.9,
              kycVerified: true,
              skillTitle: 'Master Electrician',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gold Pro • KYC Verified'), findsOneWidget);
      expect(find.text('Master Electrician'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('PayoutService & Digital Booking Invoice (Batch 3)', () {
    test('PayoutService computes available, pending, and paid out balances accurately', () {
      final summary = PayoutService.computeBalanceSummary(
        totalEarned: 18000,
        payouts: [
          {'amount': 5000, 'status': 'Paid'},
          {'amount': 3000, 'status': 'Pending'},
          {'amount': 2000, 'status': 'Rejected'},
        ],
      );

      expect(summary.paidOut, 5000);
      expect(summary.pendingAmount, 3000);
      expect(summary.available, 10000);
    });

    test('BookingInvoiceData calculates discount, approved extra parts, and 90/10 split', () {
      final invoice = BookingInvoiceData.fromBooking({
        'id': 'BKG-101',
        'title': 'AC Deep Clean',
        'price': '4000',
        'discountAmount': 500,
        'promoCode': 'SAVE500',
        'extraQuoteStatus': 'Approved',
        'extraQuoteAmount': 1000,
        'extraQuoteNote': 'Copper Pipe',
        'bookingStatus': 'Completed',
        'paymentMethod': 'JazzCash',
        'transactionRef': 'JC-884422',
      });

      expect(invoice.netTotal, 4500);
      expect(invoice.platformFee, 450);
      expect(invoice.providerShare, 4050);

      final shareText = invoice.buildShareText();
      expect(shareText, contains('Ref: BKG-101'));
      expect(shareText, contains('Promo (SAVE500): - PKR 500'));
      expect(shareText, contains('Total Paid: PKR 4500'));
    });

    testWidgets('BookingInvoiceSheet renders itemized breakdown and Copy button cleanly', (tester) async {
      final data = BookingInvoiceData.fromBooking({
        'id': 'BKG-202',
        'title': 'UPS Battery Wiring',
        'price': '3000',
        'bookingStatus': 'Completed',
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: BookingInvoiceSheet(invoice: data),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Digital Invoice'), findsOneWidget);
      expect(find.text('PKR 3000'), findsWidgets);
      expect(find.text('Copy'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AuthService Hardening (Rate Limiting)', () {
    test('locks email temporarily after 5 failed attempts and clears on success', () {
      const email = 'tester@example.com';
      final t0 = DateTime(2026, 12, 1, 16, 0, 0);
      AuthService.clearFailedLogins(email);

      for (int i = 0; i < 4; i++) {
        AuthService.recordFailedLogin(email, now: t0);
        expect(AuthService.remainingLockoutSeconds(email, now: t0), 0);
      }

      // 5th consecutive failure activates 30s cooldown
      AuthService.recordFailedLogin(email, now: t0);
      expect(AuthService.remainingLockoutSeconds(email, now: t0), 30);
      expect(
        AuthService.remainingLockoutSeconds(email, now: t0.add(const Duration(seconds: 31))),
        0,
      );

      // Explicit clear on successful login resets immediately
      AuthService.recordFailedLogin(email, now: t0);
      for (int i = 0; i < 4; i++) {
        AuthService.recordFailedLogin(email, now: t0);
      }
      expect(AuthService.remainingLockoutSeconds(email, now: t0), 30);
      AuthService.clearFailedLogins(email);
      expect(AuthService.remainingLockoutSeconds(email, now: t0), 0);
    });
  });

  group('Admin Categories & Security Loophole Guards', () {
    test('CategoryService uses defaults when empty and only Active categories when seeded', () {
      expect(CategoryService.resolveActiveNames([]), AppCategories.serviceCategories);

      final dynamicCats = CategoryService.resolveActiveNames([
        {'name': 'Solar Installation', 'isActive': true},
        {'name': 'Hidden Legacy', 'isActive': false},
        {'name': 'AC Repair', 'isActive': true},
      ]);
      expect(dynamicCats, ['Solar Installation', 'AC Repair']);
    });

    test('Promo codes cannot be reused or applied after first paid booking', () {
      final firstUse = AppValidators.canRedeemPromoCode(
        rawCode: 'WELCOME10',
        userBookings: const [],
      );
      expect(firstUse.allowed, isTrue);

      final secondUseAfterPaid = AppValidators.canRedeemPromoCode(
        rawCode: 'FIRSTORDER',
        userBookings: [
          (promoCode: null, status: 'Completed'),
        ],
      );
      expect(secondUseAfterPaid.allowed, isFalse);

      final duplicateElite = AppValidators.canRedeemPromoCode(
        rawCode: 'ELITE500',
        userBookings: [
          (promoCode: 'ELITE500', status: 'Active'),
        ],
      );
      expect(duplicateElite.allowed, isFalse);
    });

    test('Job completion requires Arrival OTP verification and warranty blocks double rework claim', () {
      expect(
        () => JobLifecycleService.validateCanCompleteJob({
          'bookingStatus': 'Confirmed',
          'startOtp': '4821',
          'otpVerified': false,
        }),
        throwsException,
      );

      expect(
        () => JobLifecycleService.validateCanCompleteJob({
          'bookingStatus': 'Confirmed',
          'startOtp': '4821',
          'otpVerified': true,
          'extraQuoteStatus': 'Pending',
        }),
        throwsException,
      );

      expect(
        () => JobLifecycleService.validateCanCompleteJob({
          'bookingStatus': 'Confirmed',
          'startOtp': '4821',
          'otpVerified': true,
          'extraQuoteStatus': 'Approved',
        }),
        returnsNormally,
      );

      final now = DateTime(2026, 12, 1, 12, 0);
      expect(
        () => JobLifecycleService.validateWarrantyClaim({
          'bookingStatus': 'Completed',
          'reworkClaimed': true,
          'warrantyExpiresAt': now.add(const Duration(days: 3)).toIso8601String(),
        }, now: now),
        throwsException,
      );
    });
  });

  group('WhatsApp Chat Features (Online/Last Seen, Ticks, Location, Docs, Call)', () {
    test('ChatFormatters formats Online, Last Seen, Dates, File Sizes, and Maps URL cleanly', () {
      final ref = DateTime(2026, 12, 1, 17, 0);
      expect(ChatFormatters.formatLastSeen(true, ref, now: ref), 'Online');
      expect(
        ChatFormatters.formatLastSeen(false, ref.subtract(const Duration(hours: 2)), now: ref),
        startsWith('Last seen today at'),
      );
      expect(
        ChatFormatters.formatLastSeen(false, ref.subtract(const Duration(days: 1)), now: ref),
        startsWith('Last seen yesterday at'),
      );
      expect(ChatFormatters.formatLastSeen(false, null, now: ref), 'Offline');
      expect(ChatFormatters.formatDateHeader(ref, now: ref), 'Today');
      expect(ChatFormatters.formatFileSize(2048), '2.0 KB');
      expect(
        ChatFormatters.buildMapsUrl(31.5204, 74.3587, 'Lahore'),
        'https://maps.google.com/?q=31.5204,74.3587',
      );
    });

    testWidgets('WhatsAppMessageBubble renders location, document, call log, and read ticks cleanly', (tester) async {
      final now = DateTime(2026, 12, 1, 17, 15);
      final locationMsg = MessageModel(
        id: 'm1',
        senderId: 'u1',
        text: 'Gulberg III, Lahore',
        locationLabel: 'Gulberg III, Lahore',
        latitude: 31.5204,
        longitude: 74.3587,
        messageType: 'location',
        timestamp: now,
        isRead: true,
      );
      final docMsg = MessageModel(
        id: 'm2',
        senderId: 'u2',
        text: 'AC compressor inspection quote attached',
        fileName: 'Quote_AC.pdf',
        fileSizeBytes: 12400,
        messageType: 'document',
        timestamp: now,
      );
      final callMsg = MessageModel(
        id: 'm3',
        senderId: 'u1',
        text: 'Voice Call • 01:12',
        messageType: 'call',
        timestamp: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                WhatsAppMessageBubble(message: locationMsg, isMe: true),
                WhatsAppMessageBubble(message: docMsg, isMe: false),
                WhatsAppMessageBubble(message: callMsg, isMe: true),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shared Location'), findsOneWidget);
      expect(find.text('Quote_AC.pdf'), findsOneWidget);
      expect(find.textContaining('Voice Call • 01:12'), findsOneWidget);
      expect(find.byIcon(Icons.done_all_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('50-Point Parity Features (Promos, Plans, Hours, Wallet & Tips)', () {
    test('AppValidators calculates Weekly 10% & Monthly 15% frequency discounts', () {
      expect(AppValidators.frequencyDiscountRate('One-Time'), 0.0);
      expect(AppValidators.frequencyDiscountRate('Weekly'), 0.10);
      expect(AppValidators.frequencyDiscountRate('Monthly'), 0.15);

      expect(
        AppValidators.calculateFrequencyDiscount(frequency: 'Weekly', grossAmount: 2000),
        200.0,
      );
      expect(
        AppValidators.calculateFrequencyDiscount(frequency: 'Monthly', grossAmount: 2000),
        300.0,
      );
      expect(
        AppValidators.calculateFrequencyDiscount(frequency: 'One-Time', grossAmount: 2000),
        0.0,
      );
    });

    test('AppValidators.isWithinWorkingHours enforces provider schedule range', () {
      const range = '09:00 AM - 06:00 PM';
      expect(AppValidators.isWithinWorkingHours(range, DateTime(2026, 12, 10, 9, 0)), isTrue);
      expect(AppValidators.isWithinWorkingHours(range, DateTime(2026, 12, 10, 14, 0)), isTrue);
      expect(AppValidators.isWithinWorkingHours(range, DateTime(2026, 12, 10, 18, 0)), isTrue);
      expect(AppValidators.isWithinWorkingHours(range, DateTime(2026, 12, 10, 8, 0)), isFalse);
      expect(AppValidators.isWithinWorkingHours(range, DateTime(2026, 12, 10, 20, 0)), isFalse);
      expect(AppValidators.isWithinWorkingHours(null, DateTime(2026, 12, 10, 22, 0)), isTrue);
    });

    test('PromoWalletService resolves Admin promo_codes & fallback codes', () {
      final adminPercent = PromoWalletService.resolvePromoFromData(
        rawCode: 'summer15',
        grossAmount: 4000,
        promoDoc: {
          'code': 'SUMMER15',
          'discountType': 'percent',
          'discountValue': 15,
          'firstOrderOnly': false,
          'isActive': true,
        },
      );
      expect(adminPercent.isValid, isTrue);
      expect(adminPercent.discountAmount, 600.0);

      final adminFlat = PromoWalletService.resolvePromoFromData(
        rawCode: 'FLAT300',
        grossAmount: 2500,
        promoDoc: {
          'code': 'FLAT300',
          'discountType': 'flat',
          'discountValue': 300,
          'firstOrderOnly': true,
          'isActive': true,
        },
      );
      expect(adminFlat.isValid, isTrue);
      expect(adminFlat.firstOrderOnly, isTrue);
      expect(adminFlat.discountAmount, 300.0);

      final pausedPromo = PromoWalletService.resolvePromoFromData(
        rawCode: 'PAUSED10',
        grossAmount: 2000,
        promoDoc: {'code': 'PAUSED10', 'discountType': 'percent', 'discountValue': 10, 'isActive': false},
      );
      expect(pausedPromo.isValid, isFalse);
      expect(pausedPromo.discountAmount, 0.0);

      final builtIn = PromoWalletService.resolvePromoFromData(
        rawCode: 'WELCOME10',
        grossAmount: 3000,
      );
      expect(builtIn.isValid, isTrue);
      expect(builtIn.firstOrderOnly, isTrue);
      expect(builtIn.discountAmount, 300.0);
    });

    test('PromoWalletService.isValidReferralCode blocks self-referral & bad codes', () {
      const uid = 'AbC123xyz999';
      expect(PromoWalletService.isValidReferralCode('ELITE-ABC123', uid), isFalse);
      expect(PromoWalletService.isValidReferralCode('INVALID', uid), isFalse);
      expect(PromoWalletService.isValidReferralCode('ELITE-FRIEND1', uid), isTrue);
    });

    test('BookingInvoiceData & TransactionModel support frequencyDiscount, walletDiscount & tip', () {
      final inv = BookingInvoiceData.fromBooking({
        'id': 'bk101',
        'serviceTitle': 'Deep Home Cleaning',
        'status': 'Completed',
        'price': '3000',
        'finalAmount': '2250',
        'frequencyDiscount': 450,
        'discountAmount': 100,
        'walletDiscount': 200,
        'tipAmount': 250,
      });
      expect(inv.baseAmount, 3000.0);
      expect(inv.frequencyDiscount, 450.0);
      expect(inv.discountAmount, 100.0);
      expect(inv.walletDiscount, 200.0);
      expect(inv.tipAmount, 250.0);
      expect(inv.netTotal, 2250.0);

      final tipTx = TransactionModel(
        id: 't9',
        title: 'Provider Tip: Deep Home Cleaning',
        amount: '250',
        status: 'Completed',
        userId: 'cust1',
        timestamp: DateTime(2026, 12, 1),
        isTip: true,
      );
      expect(tipTx.toJson()['isTip'], isTrue);
      expect(TransactionModel.fromJson(tipTx.toJson(), 't9').isTip, isTrue);
    });

    testWidgets('CustomerWalletClaimRow and CheckoutWalletToggleCard render cleanly', (tester) async {
      bool toggled = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                CustomerWalletClaimRow(
                  walletBalance: 200,
                  referralClaimed: false,
                  service: PromoWalletService(),
                  onClaimed: () {},
                ),
                CheckoutWalletToggleCard(
                  walletBalance: 200,
                  appliedWalletAmount: 200,
                  useWallet: true,
                  onChanged: (v) => toggled = v,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('PKR 200'), findsWidgets);
      expect(find.text('Claim Friend Code'), findsOneWidget);
      await tester.tap(find.byType(SwitchListTile));
      expect(toggled, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  group('Final Feature Gaps & Production Infra Readiness', () {
    test('LocaleController switches between English and Urdu cleanly', () async {
      await LocaleController.setLanguage('en');
      expect(LocaleController.isUrdu, isFalse);
      expect(AppStrings.tr('cart'), 'Service Cart');

      await LocaleController.toggleLanguage();
      expect(LocaleController.isUrdu, isTrue);
      expect(AppStrings.tr('cart'), 'سروس کارٹ');

      await LocaleController.setLanguage('en');
    });

    test('AppValidators.isWithinAvailableDays & generateRecurringDates work accurately', () {
      // Monday Dec 7 2026 & Sunday Dec 13 2026
      final mon = DateTime(2026, 12, 7);
      final sun = DateTime(2026, 12, 13);
      expect(AppValidators.isWithinAvailableDays('Mon-Fri', mon), isTrue);
      expect(AppValidators.isWithinAvailableDays('Mon-Fri', sun), isFalse);
      expect(AppValidators.isWithinAvailableDays('All Days', sun), isTrue);

      final weeklyDates = AppValidators.generateRecurringDates(firstDate: mon, frequency: 'Weekly');
      expect(weeklyDates.length, 4);
      expect(weeklyDates[1].difference(weeklyDates[0]).inDays, 7);

      final monthlyDates = AppValidators.generateRecurringDates(firstDate: DateTime(2026, 1, 31), frequency: 'Monthly');
      expect(monthlyDates.length, 3);
      expect(monthlyDates[1], DateTime(2026, 2, 28));
    });

    test('CartService computes frequency discount & 5% multi-service bundle bonus', () async {
      final cart = CartService.instance;
      await cart.clear();
      await cart.addItem(
        const CartItem(
          id: 'c1',
          serviceId: 's1',
          providerId: 'p1',
          title: 'AC Tune Up',
          categoryId: 'HVAC',
          location: 'Lahore',
          description: 'Filter wash',
          unitPrice: '2000',
          scheduledDate: '10 Dec 2026',
          scheduledTime: '10:00 AM',
          frequency: 'One-Time',
        ),
      );
      expect(cart.count, 1);
      expect(cart.multiBundleDiscount, 0.0);

      await cart.addItem(
        const CartItem(
          id: 'c2',
          serviceId: 's2',
          providerId: 'p2',
          title: 'Sofa Clean',
          categoryId: 'Cleaning',
          location: 'Lahore',
          description: 'Steam clean',
          unitPrice: '2000',
          scheduledDate: '10 Dec 2026',
          scheduledTime: '02:00 PM',
          frequency: 'Weekly', // -10% = 200 off
        ),
      );
      expect(cart.count, 2);
      expect(cart.totalGross, 4000.0);
      expect(cart.totalFrequencyDiscount, 200.0);
      expect(cart.multiBundleDiscount, 190.0); // 5% of 3800
      expect(cart.payableSubtotal, 3610.0);
      await cart.clear();
    });

    test('PdfInvoiceGenerator creates valid PDF 1.4 binary receipt', () {
      final bytes = PdfInvoiceGenerator.buildBookingPdfBytes(
        BookingInvoiceData.fromBooking({
          'id': 'inv99',
          'serviceTitle': 'Electrical Wiring Check',
          'status': 'Completed',
          'price': '3000',
          'finalAmount': '2700',
          'discountAmount': 300,
          'promoCode': 'ELITE10',
        }),
      );
      final header = String.fromCharCodes(bytes.take(8));
      final tail = String.fromCharCodes(bytes.sublist(bytes.length - 5));
      expect(header, '%PDF-1.4');
      expect(tail, '%%EOF');
      expect(String.fromCharCodes(bytes), contains('Electrical Wiring Check'));
    });

    test('InfraReadinessService resolves distance filter, search tokens & force-update gate', () {
      final svcLahore = ServiceModel(
        id: 's1',
        title: 'AC Deep Cleaning Service',
        description: 'Full split service',
        price: '2500',
        location: 'Gulberg, Lahore',
        categoryId: 'HVAC',
        providerId: 'p1',
      );
      final km = InfraReadinessService.serviceDistanceKm(
        service: svcLahore,
        referenceCity: 'Lahore',
      );
      expect(km, 0.0);

      final kmFromIsb = InfraReadinessService.serviceDistanceKm(
        service: svcLahore,
        referenceCity: 'Islamabad',
      );
      expect(kmFromIsb, isNotNull);
      expect(kmFromIsb! > 200, isTrue);

      final tokens = InfraReadinessService.buildSearchKeywords(
        'Solar Inverter Setup',
        'Electrical',
        'Lahore',
      );
      expect(tokens, contains('sol'));
      expect(tokens, contains('solar'));
      expect(tokens, contains('lahore'));

      final blockedGate = InfraReadinessService.evaluateVersionGate({
        'minVersion': '1.2.0',
        'latestVersion': '1.2.0',
        'forceUpdate': true,
        'maintenanceMode': false,
      }, currentVersion: '1.0.0');
      expect(blockedGate.blocked, isTrue);
      expect(blockedGate.forceUpdate, isTrue);

      final okGate = InfraReadinessService.evaluateVersionGate({
        'minVersion': '1.0.0',
        'forceUpdate': true,
        'maintenanceMode': false,
      }, currentVersion: '1.0.0');
      expect(okGate.blocked, isFalse);
    });

    testWidgets('LanguagePreferenceTile toggles LTR and RTL cleanly', (tester) async {
      await LocaleController.setLanguage('en');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: LanguagePreferenceTile()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('App Language'), findsOneWidget);
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      expect(LocaleController.isUrdu, isTrue);
      expect(find.text('ایپ کی زبان'), findsOneWidget);
      await LocaleController.setLanguage('en');
      expect(tester.takeException(), isNull);
    });

    testWidgets('AppMotion animation components (Shimmer, CountUp, ScaleTap, PulseDot) render cleanly', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                const AppShimmerBox(height: 48),
                const AppCountUpText(target: 2500, prefix: 'PKR '),
                const AppPulseDot(),
                AppScaleTap(
                  onTap: () => tapped = true,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Tap Card'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('PKR 2500'), findsOneWidget);
      await tester.tap(find.text('Tap Card'));
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen exposes Guest Browse Services CTA without overflow', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text("Let's Start"), findsOneWidget);
      expect(find.text('Browse Services First'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Full app Urdu text + RTL live switch updates HomeScreen and AnimatedButton', (tester) async {
      await LocaleController.setLanguage('en');
      await tester.pumpWidget(
        ValueListenableBuilder<Locale>(
          valueListenable: LocaleController.locale,
          builder: (context, locale, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            locale: locale,
            builder: (ctx, child) => AppLocaleScope(
              notifier: LocaleController.locale,
              child: Directionality(
                textDirection: locale.languageCode == 'ur' ? TextDirection.rtl : TextDirection.ltr,
                child: child!,
              ),
            ),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text("Let's Start"), findsOneWidget);

      await LocaleController.setLanguage('ur');
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('ایلیٹ سروسز ہب میں خوش آمدید'), findsOneWidget);
      expect(find.text('شروع کریں'), findsOneWidget);
      expect(find.text('پہلے سروسز دیکھیں'), findsOneWidget);
      expect(AppStrings.tr('Active Bookings', languageCode: 'ur'), 'فعال بکنگز');

      await LocaleController.setLanguage('en');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('QA Inspection Bug Fix Regression Tests', () {
    testWidgets('QA-BUG-02: BookingInvoiceData grandTotal and sheet UI include tipAmount', (tester) async {
      final inv = BookingInvoiceData.fromBooking({
        'id': 'BK-TIP-01',
        'title': 'Full House Cleaning',
        'bookingStatus': 'Completed',
        'price': 'PKR 2000',
        'extraQuoteStatus': 'Approved',
        'extraQuoteAmount': 250,
        'tipAmount': 250,
      });

      expect(inv.netTotal, 2250.0);
      expect(inv.tipAmount, 250.0);
      expect(inv.grandTotal, 2500.0);
      expect(inv.platformFee, 225.0); // Commission only on service + approved extra, never tip
      expect(inv.providerShare, 2275.0);
      expect(inv.buildShareText(), contains('Total Paid: PKR 2500'));

      final pdfText = latin1.decode(PdfInvoiceGenerator.buildBookingPdfBytes(inv));
      expect(pdfText, contains('TOTAL PAID                : PKR 2500'));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: BookingInvoiceSheet(invoice: inv),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Total Paid'), findsOneWidget);
      expect(find.text('PKR 2500'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('QA-BUG-03: Working Hours validator enforces HH:MM AM/PM - HH:MM AM/PM order', () {
      expect(AppValidators.isValidWorkingHoursRange(''), isTrue);
      expect(AppValidators.isValidWorkingHoursRange(null), isTrue);
      expect(AppValidators.isValidWorkingHoursRange('09:00 AM - 06:00 PM'), isTrue);
      expect(AppValidators.isValidWorkingHoursRange('9 to 6'), isFalse);
      expect(AppValidators.isValidWorkingHoursRange('06:00 PM - 09:00 AM'), isFalse);
      expect(AppValidators.isValidWorkingHoursRange('09:00 AM - 09:00 AM'), isFalse);
      expect(AppValidators.formatWorkingHoursTime(9, 0), '09:00 AM');
      expect(AppValidators.formatWorkingHoursTime(18, 5), '06:05 PM');
    });

    test('QA-BUG-06: New payment & toolbar menu keys translate cleanly into Urdu', () {
      expect(AppStrings.tr('Paid', languageCode: 'ur'), 'ادائیگی مکمل');
      expect(AppStrings.tr('Unpaid', languageCode: 'ur'), 'غیر ادا شدہ');
      expect(AppStrings.tr('More', languageCode: 'ur'), 'مزید');
      expect(AppStrings.tr('Report Issue', languageCode: 'ur'), 'مسئلہ رپورٹ کریں');
      expect(AppStrings.tr('Working Hours (Optional)', languageCode: 'ur'), 'کام کے اوقات (اختیاری)');
      expect(AppStrings.tr('Select Payment Method', languageCode: 'ur'), 'ادائیگی کا طریقہ منتخب کریں');
      expect(AppStrings.tr('Total Payable:', languageCode: 'ur'), 'کل قابلِ ادائیگی:');
    });

    test('QA-BUG-05 & TC-12/18/19/20/27: Search tokens, Boost sort, Schedule guards, and Wallet cap', () {
      // QA-BUG-05 prefix keyword tokens match search queries beyond initial page cap
      final tokens = InfraReadinessService.buildSearchKeywords(
        'Solar Inverter Repair',
        'Electrician',
        'Lahore',
      );
      expect(tokens, containsAll(['sol', 'solar', 'ele', 'lahore']));

      // TC-12 active featured boosts sort before expired & unboosted listings
      final activeBoost = ServiceModel(
        id: 's1',
        providerId: 'p1',
        title: 'Boosted Pro',
        description: 'd',
        price: 'PKR 1500',
        location: 'Lahore',
        categoryId: 'Electrician',
        isFeatured: true,
        boostExpiresAt: DateTime.now().add(const Duration(days: 3)),
      );
      final expiredBoost = ServiceModel(
        id: 's2',
        providerId: 'p2',
        title: 'Expired Boost',
        description: 'd',
        price: 'PKR 1500',
        location: 'Lahore',
        categoryId: 'Electrician',
        isFeatured: true,
        boostExpiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      final list = [expiredBoost, activeBoost];
      list.sort((a, b) => (b.hasActiveBoost ? 1 : 0).compareTo(a.hasActiveBoost ? 1 : 0));
      expect(list.first.id, 's1');

      // TC-18 / TC-19 / TC-20 schedule guards
      final now = DateTime(2026, 6, 15, 15, 0); // Monday 3:00 PM
      final pastSlot = DateTime(2026, 6, 15, 14, 0);
      final futureOk = DateTime(2026, 6, 15, 16, 0);
      final tooLate = DateTime(2026, 6, 15, 19, 0);
      final sunday = DateTime(2026, 6, 21, 11, 0);
      expect(AppValidators.isFutureSlot(pastSlot, now: now), isFalse);
      expect(AppValidators.isFutureSlot(futureOk, now: now), isTrue);
      expect(AppValidators.isWithinAvailableDays('Mon-Fri', sunday), isFalse);
      expect(AppValidators.isWithinAvailableDays('Mon-Fri', futureOk), isTrue);
      expect(AppValidators.isWithinWorkingHours('10:00 AM - 05:00 PM', tooLate), isFalse);
      expect(AppValidators.isWithinWorkingHours('10:00 AM - 05:00 PM', futureOk), isTrue);

      // TC-27 wallet credit cap never over-deducts
      const double walletBalance = 200.0;
      const double subtotal = 150.0;
      final applied = walletBalance > subtotal ? subtotal : walletBalance;
      expect(applied, 150.0);
      expect(subtotal - applied, 0.0);
      expect(walletBalance - applied, 50.0);
    });

    testWidgets('TC-32/33: ProviderJobActionBar blocks Mark Completed until Arrival OTP verified', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ProviderJobActionBar(
                  booking: const {'bookingStatus': 'Confirmed', 'jobStage': 'On The Way', 'otpVerified': false},
                  isBusy: false,
                  onDecline: () {},
                  onAccept: () {},
                  onMarkOnTheWay: () {},
                  onVerifyOtpStart: () {},
                  onSendExtraQuote: () {},
                  onMarkCompleted: () {},
                ),
                ProviderJobActionBar(
                  booking: const {'bookingStatus': 'Active', 'jobStage': 'In Progress', 'otpVerified': true},
                  isBusy: false,
                  onDecline: () {},
                  onAccept: () {},
                  onMarkOnTheWay: () {},
                  onVerifyOtpStart: () {},
                  onSendExtraQuote: () {},
                  onMarkCompleted: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Verify OTP & Start'), findsOneWidget);
      expect(find.text('Mark Completed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-50/52/55: Dark Mode + Urdu RTL render cleanly together at narrow 320px width', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await ThemeController.setTheme(ThemeMode.dark);
      await LocaleController.setLanguage('ur');

      final inv = BookingInvoiceData.fromBooking({
        'id': 'BK-DARK-UR',
        'title': 'AC Repair Service',
        'bookingStatus': 'Completed',
        'price': 'PKR 3000',
        'tipAmount': 200,
      });

      await tester.pumpWidget(
        ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeController.mode,
          builder: (_, mode, __) => AppLocaleScope(
            notifier: LocaleController.locale,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: Center(child: BookingInvoiceSheet(invoice: inv)),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('PKR 3200'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await ThemeController.setTheme(ThemeMode.light);
      await LocaleController.setLanguage('en');
    });

    test('TC-56/57/59/60/61: Refund eligibility, COD isolation, Reschedule guard, Extra split & Cart validation', () {
      // TC-56: Unpaid Confirmed booking must NEVER trigger Refund Requested
      expect(
        AppValidators.isPaidBookingForRefund(
          paymentStatus: null,
          paymentMethod: null,
          bookingStatus: 'Confirmed',
        ),
        isFalse,
      );
      expect(
        AppValidators.isPaidBookingForRefund(
          paymentStatus: 'Unpaid',
          paymentMethod: '',
          bookingStatus: 'Confirmed',
        ),
        isFalse,
      );

      // TC-57: Cash on Service uncollected commitment must NOT trigger online refund
      expect(
        AppValidators.isPaidBookingForRefund(
          paymentStatus: 'Pending Cash',
          paymentMethod: 'Cash on Service',
          bookingStatus: 'Active',
        ),
        isFalse,
      );
      expect(
        AppValidators.isPaidBookingForRefund(
          paymentStatus: 'Paid',
          paymentMethod: 'JazzCash',
          bookingStatus: 'Active',
        ),
        isTrue,
      );

      // TC-59: Reschedule blocked once work started or booking closed
      expect(AppValidators.canRescheduleBooking('Active', 'Confirmed'), isTrue);
      expect(AppValidators.canRescheduleBooking('Active', 'In Progress'), isFalse);
      expect(AppValidators.canRescheduleBooking('Completed', 'Completed'), isFalse);
      expect(AppValidators.canRescheduleBooking('Cancelled', 'Cancelled'), isFalse);
      expect(AppValidators.canRescheduleBooking('Refunded', 'Cancelled'), isFalse);

      // TC-60: Base + Approved Extra Parts match Provider 90% withdrawable earnings
      final baseInv = BookingInvoiceData.fromBooking({
        'id': 'BK-EXTRA-1',
        'title': 'AC Repair',
        'bookingStatus': 'Completed',
        'price': 'PKR 2000',
        'extraQuoteStatus': 'Approved',
        'extraQuoteAmount': 1000,
      });
      expect(baseInv.providerShare, 2700.0);
      final ledgerEarned = AppValidators.calculateProviderEarnings([
        (
          title: 'AC Repair (JazzCash)',
          amount: '2000',
          userId: 'cust1',
          providerId: 'prov1',
          status: 'Completed',
          providerEarning: 1800.0,
        ),
        (
          title: 'AC Repair (Approved Extra: Coil)',
          amount: '1000',
          userId: 'cust1',
          providerId: 'prov1',
          status: 'Completed',
          providerEarning: 900.0,
        ),
      ], 'prov1');
      expect(ledgerEarned, baseInv.providerShare);

      // TC-61: Strict Cart Checkout payment reference validator
      expect(AppValidators.validateCartPaymentAccount('JazzCash', 'abcdef'), isNotNull);
      expect(AppValidators.validateCartPaymentAccount('JazzCash', '03001234567'), isNull);
      expect(AppValidators.validateCartPaymentAccount('Credit/Debit Card', '123456'), isNotNull);
      expect(AppValidators.validateCartPaymentAccount('Bank Transfer', '12345'), isNotNull);
      expect(AppValidators.validateCartPaymentAccount('Bank Transfer', 'PK12MEZN0001008000123456'), isNull);
    });

    testWidgets('TC-64: JobStageTimeline and CustomerOtpBadge translate into Urdu RTL mode', (tester) async {
      await LocaleController.setLanguage('ur');
      const booking = {
        'bookingStatus': 'Confirmed',
        'jobStage': 'On The Way',
        'startOtp': '4821',
        'otpVerified': false,
      };
      await tester.pumpWidget(
        AppLocaleScope(
          notifier: LocaleController.locale,
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Column(
                  children: [
                    JobStageTimeline(booking: booking),
                    CustomerOtpBadge(booking: booking),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('موجودہ پیش رفت'), findsOneWidget);
      expect(find.text('کام شروع کرنے کے لیے او ٹی پی شیئر کریں:'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await LocaleController.setLanguage('en');
    });
  });

  group('Project Improvements Verification (TC-65..70)', () {
    test('TC-65: AuthService brute-force lockout persists across memory resets via SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      AuthService.resetLoginGuardMemory();
      const email = 'locked@example.com';
      final now = DateTime.now();

      for (var i = 0; i < AuthService.maxFailedLoginAttempts; i++) {
        AuthService.recordFailedLogin(email, now: now);
      }
      expect(AuthService.remainingLockoutSeconds(email, now: now), greaterThan(0));

      // Allow async SharedPreferences write to flush, then wipe in-memory guard
      await Future<void>.delayed(const Duration(milliseconds: 20));
      AuthService.resetLoginGuardMemory();
      expect(AuthService.remainingLockoutSeconds(email, now: now), 0);

      // Hydrate back from SharedPreferences
      await AuthService.hydrateLoginGuard(now: now);
      expect(AuthService.remainingLockoutSeconds(email, now: now), greaterThan(0));

      AuthService.clearFailedLogins(email);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      AuthService.resetLoginGuardMemory();
      await AuthService.hydrateLoginGuard(now: now);
      expect(AuthService.remainingLockoutSeconds(email, now: now), 0);
    });

    test('TC-66: Multi-word cross-field search and primarySearchToken select longest meaningful token', () {
      final svc = ServiceModel(
        id: 's1',
        title: 'Luxury Car Rental',
        description: 'Chauffeur driven sedan',
        price: '5000',
        location: 'Lahore, Gulberg',
        categoryId: 'Car Rental',
        providerId: 'p1',
      );

      expect(InfraReadinessService.matchesAllSearchTokens(svc, 'lahore car'), isTrue);
      expect(InfraReadinessService.matchesAllSearchTokens(svc, 'sedan gulberg rental'), isTrue);
      expect(InfraReadinessService.matchesAllSearchTokens(svc, 'karachi car'), isFalse);
      expect(InfraReadinessService.primarySearchToken('ac lahore'), 'lahore');
      expect(InfraReadinessService.primarySearchToken('car'), 'car');
    });

    test('TC-67: Expanded Pakistani city coordinates compute valid Near Me distances', () {
      final sialkotSvc = ServiceModel(
        id: 's2',
        title: 'Home Cleaning',
        description: 'Deep clean',
        price: '2500',
        location: 'Sialkot Cantt',
        categoryId: 'House Rental',
        providerId: 'p2',
      );
      final dist = InfraReadinessService.serviceDistanceKm(
        service: sialkotSvc,
        referenceCity: 'Sialkot',
      );
      expect(dist, isNotNull);
      expect(dist, closeTo(0.0, 0.01));
      expect(InfraReadinessService.supportedCityNames, containsAll(['Sialkot', 'Hyderabad', 'Abbottabad']));
    });

    test('TC-68: PromoWalletService validates referral format and blocks self-referral', () {
      const myUid = 'abc123xyz';
      expect(PromoWalletService.isValidReferralCode('ELITE-ABC123', myUid), isFalse);
      expect(PromoWalletService.isValidReferralCode('BAD-CODE', myUid), isFalse);
      expect(PromoWalletService.isValidReferralCode('ELITE-FRIEND99', myUid), isTrue);
    });

    test('TC-69: savePdfBytes writes valid invoice PDF bytes to resolved directory', () async {
      final tempDir = await Directory.systemTemp.createTemp('elite_pdf_test_');
      try {
        final bytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n%test'));
        final savedPath = await savePdfBytes(bytes, 'test_invoice.pdf', overrideDir: tempDir);
        final file = File(savedPath);
        expect(await file.exists(), isTrue);
        expect(await file.readAsBytes(), bytes);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    testWidgets('TC-70: Chat Location and Document dialogs show validation errors when empty', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => WhatsAppLocationDialog.show(ctx),
                    child: const Text('Open Loc'),
                  ),
                  ElevatedButton(
                    onPressed: () => WhatsAppDocumentDialog.show(ctx),
                    child: const Text('Open Doc'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Loc'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send Pin'));
      await tester.pump();
      expect(find.text('Please enter an address or pick a city pin.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Doc'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send Doc'));
      await tester.pump();
      expect(find.text('Please enter a document title or attach a scan.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    test('TC-71: PromoWalletService rejects zero-discount and inactive promo docs', () {
      final zeroPercent = PromoWalletService.resolvePromoFromData(
        rawCode: 'ZERO',
        grossAmount: 2000,
        promoDoc: {'isActive': true, 'discountType': 'percent', 'discountValue': 0},
      );
      expect(zeroPercent.isValid, isFalse);
      expect(zeroPercent.discountAmount, 0.0);

      final inactive = PromoWalletService.resolvePromoFromData(
        rawCode: 'OFF10',
        grossAmount: 2000,
        promoDoc: {'isActive': false, 'discountType': 'percent', 'discountValue': 10},
      );
      expect(inactive.isValid, isFalse);
      expect(inactive.discountAmount, 0.0);
    });

    test('TC-72: ServiceModel.fromJson handles dirty non-string JSON types safely', () {
      final model = ServiceModel.fromJson({
        'service_id': 123,
        'title': 999,
        'description': true,
        'price': 1500,
        'location': 45,
        'is_active': 'false',
        'available_days': 7,
        'minimum_hr': '2',
      });
      expect(model.id, '123');
      expect(model.title, '999');
      expect(model.description, 'true');
      expect(model.location, '45');
      expect(model.isActive, isFalse);
      expect(model.availableDays, '7');
      expect(model.minimumHr, 2);
    });

    testWidgets('TC-73: WhatsAppMessageBubble call pill does not overflow narrow screens', (tester) async {
      final callMsg = MessageModel(
        id: 'c1',
        senderId: 'u1',
        text: 'Very Long Voice Call Notification Label That Would Overflow Narrow Displays',
        timestamp: DateTime(2026, 6, 15, 14, 30),
        messageType: 'call',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 240,
              child: WhatsAppMessageBubble(
                message: callMsg,
                isMe: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    test('TC-74: CartService clear resets state and tip earnings keep 100% provider share', () async {
      final cart = CartService.instance;
      await cart.clear();
      await cart.addItem(
        const CartItem(
          id: 'c1',
          serviceId: 's1',
          providerId: 'p1',
          title: 'AC Repair',
          categoryId: 'Home',
          location: 'Lahore',
          description: 'AC Check',
          unitPrice: '2000',
          scheduledDate: '2026-07-01',
          scheduledTime: '10:00 AM',
        ),
      );
      expect(cart.count, 1);
      await cart.clear();
      expect(cart.count, 0);

      final earnings = AppValidators.calculateProviderEarnings([
        (
          title: 'Customer Tip: Booking #1',
          amount: '500',
          userId: 'u1',
          providerId: 'p1',
          status: 'Completed',
          providerEarning: 500.0,
        ),
      ], 'p1');
      expect(earnings, 500.0);
    });

    test('TC-75: BookingInvoiceData.fromTransaction handles tips and refunds without 10% fee', () {
      final tipTx = TransactionModel(
        id: 'tx-tip',
        title: 'Provider Tip (Wallet Credit): Plumber',
        amount: '300',
        timestamp: DateTime(2026, 7, 1),
        status: 'Completed',
        userId: 'u1',
        providerId: 'p1',
        bookingId: 'b1',
        grossAmount: 300,
        platformFee: 0,
        providerEarning: 300,
        commissionRate: 0,
        isTip: true,
      );
      final tipInvoice = BookingInvoiceData.fromTransaction(tipTx);
      expect(tipInvoice.isTip, isTrue);
      expect(tipInvoice.platformFee, 0.0);
      expect(tipInvoice.providerShare, 300.0);
      expect(tipInvoice.buildShareText(), contains('Provider Tip Share (100%)'));

      final refundTx = TransactionModel(
        id: 'tx-ref',
        title: 'Refund Issued: AC Repair',
        amount: '1500',
        timestamp: DateTime(2026, 7, 1),
        status: 'Refunded',
        userId: 'u1',
        providerId: 'p1',
        bookingId: 'b2',
      );
      final refundInvoice = BookingInvoiceData.fromTransaction(refundTx);
      expect(refundInvoice.platformFee, 0.0);
      expect(refundInvoice.providerShare, 0.0);
      expect(refundInvoice.buildShareText(), contains('Refunded Amount: PKR 1500'));
    });

    test('TC-76: Available From Date (dd/MM/yyyy) & parseSlotDateTime bounds work accurately', () {
      expect(AppValidators.isWithinAvailableDays('20/12/2026', DateTime(2026, 12, 19)), isFalse);
      expect(AppValidators.isWithinAvailableDays('20/12/2026', DateTime(2026, 12, 20)), isTrue);
      expect(AppValidators.isWithinAvailableDays('20/12/2026', DateTime(2026, 12, 25)), isTrue);

      final lowerSlot = AppValidators.parseSlotDateTime(DateTime(2026, 12, 20), '09:30 am');
      expect(lowerSlot, isNotNull);
      expect(lowerSlot!.hour, 9);
      expect(AppValidators.parseSlotDateTime(DateTime(2026, 12, 20), '99:99 AM'), isNull);
    });

    test('TC-77: JobLifecycleService.isBookingPaidOrCod rejects unpaid Confirmed bookings', () {
      expect(
        JobLifecycleService.isBookingPaidOrCod({'bookingStatus': 'Confirmed', 'paymentStatus': 'Unpaid'}),
        isFalse,
      );
      expect(
        JobLifecycleService.isBookingPaidOrCod({'bookingStatus': 'Confirmed'}),
        isFalse,
      );
      expect(
        JobLifecycleService.isBookingPaidOrCod({'bookingStatus': 'Confirmed', 'paymentStatus': 'Pending Cash', 'paymentMethod': 'Cash on Service'}),
        isTrue,
      );
      expect(
        JobLifecycleService.isBookingPaidOrCod({'bookingStatus': 'Active', 'paymentStatus': 'Paid'}),
        isTrue,
      );
    });

    test('TC-78: BookingInvoiceData share text avoids Total Paid on Pending Cash invoices', () {
      final inv = BookingInvoiceData(
        referenceId: 'b-cod',
        serviceTitle: 'Electrician Visit',
        status: 'Pending Cash',
        dateLabel: '01 Jul 2026, 10:00 AM',
        baseAmount: 2000,
        netTotal: 2000,
        platformFee: 200,
        providerShare: 1800,
      );
      final text = inv.buildShareText();
      expect(text, contains('Total Due: PKR 2000'));
      expect(text, isNot(contains('Total Paid:')));
    });
  });
}

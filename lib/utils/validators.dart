import 'dart:math' as math;

/// Pure validation and formatting helpers used across payment, booking, and auth forms.
class AppValidators {
  /// Validates a card number using digits length (13-19) and Luhn checksum.
  static bool isValidCardNumber(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 13 || digits.length > 19) return false;
    if (RegExp(r'^0+$').hasMatch(digits)) return false;

    int sum = 0;
    bool doubleDigit = false;
    for (int i = digits.length - 1; i >= 0; i--) {
      int digit = int.parse(digits[i]);
      if (doubleDigit) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      doubleDigit = !doubleDigit;
    }
    return sum % 10 == 0;
  }

  /// Validates MM/YY format and verifies the card has not expired as of [now].
  static bool isValidExpiry(String input, {DateTime? now}) {
    final trimmed = input.trim();
    final match = RegExp(r'^(0[1-9]|1[0-2])\/(\d{2})$').firstMatch(trimmed);
    if (match == null) return false;

    final month = int.parse(match.group(1)!);
    final yearTwoDigits = int.parse(match.group(2)!);
    final current = now ?? DateTime.now();
    final century = (current.year ~/ 100) * 100;
    final fullYear = century + yearTwoDigits;

    // Card is valid through the end of the expiration month
    if (fullYear < current.year) return false;
    if (fullYear == current.year && month < current.month) return false;
    return true;
  }

  static bool isValidCvv(String input) {
    return RegExp(r'^\d{3,4}$').hasMatch(input.trim());
  }

  /// Validates Pakistani mobile number for wallets like JazzCash (e.g. 03001234567 or 0300-1234567)
  static bool isValidMobileWallet(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^03\d{9}$').hasMatch(digits);
  }

  static bool isValidEmail(String input) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(input.trim());
  }

  /// Password must be at least 8 characters with at least one letter and one digit.
  static bool isStrongPassword(String input) {
    final trimmed = input.trim();
    if (trimmed.length < 8) return false;
    return RegExp(r'[A-Za-z]').hasMatch(trimmed) && RegExp(r'\d').hasMatch(trimmed);
  }

  /// Parses a numeric service price and returns it only if > 0; otherwise returns null.
  static double? parsePositivePrice(String raw) {
    final cleaned = raw.replaceAll(',', '').replaceAll(RegExp(r'PKR', caseSensitive: false), '').trim();
    final match = RegExp(r'^-?[\d]+(?:\.\d+)?$').firstMatch(cleaned);
    if (match == null) return null;
    final val = double.tryParse(cleaned);
    if (val == null || val <= 0) return null;
    return val;
  }

  /// Formats numeric price input consistently without duplicate prefixes.
  static String formatRawPriceAmount(String raw) {
    final parsed = parsePositivePrice(raw);
    if (parsed == null) return raw.trim();
    return parsed == parsed.roundToDouble() ? parsed.toInt().toString() : parsed.toStringAsFixed(2);
  }

  /// Formats a numeric or "PKR ..." price string consistently as `PKR amount`.
  static String formatPkr(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'PKR 0';
    final noPrefix = trimmed
        .replaceAll(RegExp(r'^PKR[\s:\-]*', caseSensitive: false), '')
        .replaceAll(RegExp(r'PKR', caseSensitive: false), '')
        .trim();
    if (noPrefix.isEmpty) return 'PKR 0';
    final parsed = parsePositivePrice(noPrefix);
    if (parsed != null) {
      final clean = parsed == parsed.roundToDouble()
          ? parsed.toInt().toString()
          : parsed.toStringAsFixed(2);
      return 'PKR $clean';
    }
    return 'PKR $noPrefix';
  }

  /// Validates Pakistani bank account / IBAN / mobile wallet number (10 to 24 alphanumeric/digit characters).
  static bool isValidAccountNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^[A-Za-z0-9]{10,24}$').hasMatch(cleaned);
  }

  /// Validates payment transaction reference / TID (e.g. JazzCash, EasyPaisa, or Bank Ref: 6 to 24 alphanumeric characters).
  static bool isValidTransactionId(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^[A-Za-z0-9]{6,24}$').hasMatch(cleaned);
  }

  /// Supported promotional codes for customer booking discounts.
  static const Map<String, String> activePromoCodes = {
    'WELCOME10': '10% Off First Booking',
    'ELITE500': 'Flat PKR 500 Discount',
    'FIRSTORDER': '15% Off Introductory Discount',
  };

  /// Validates promo codes and computes discount amounts.
  static ({double discountAmount, String code, String message, bool isValid}) calculatePromoDiscount({
    required String rawCode,
    required double grossAmount,
  }) {
    final cleaned = rawCode.trim().toUpperCase();
    if (cleaned.isEmpty) {
      return (discountAmount: 0.0, code: '', message: '', isValid: false);
    }
    if (grossAmount <= 0) {
      return (discountAmount: 0.0, code: cleaned, message: 'Invalid order amount', isValid: false);
    }

    if (cleaned == 'WELCOME10') {
      final discount = (grossAmount * 0.10).roundToDouble();
      return (discountAmount: discount, code: cleaned, message: '10% discount applied!', isValid: true);
    } else if (cleaned == 'ELITE500') {
      final discount = grossAmount > 500 ? 500.0 : (grossAmount * 0.5).roundToDouble();
      return (discountAmount: discount, code: cleaned, message: 'PKR 500 flat discount applied!', isValid: true);
    } else if (cleaned == 'FIRSTORDER') {
      final discount = (grossAmount * 0.15).roundToDouble();
      return (discountAmount: discount, code: cleaned, message: '15% First Order discount applied!', isValid: true);
    } else {
      return (discountAmount: 0.0, code: cleaned, message: 'Invalid or expired promo code', isValid: false);
    }
  }

  /// Prevents unlimited reuse of promo codes (1 redemption per user, first-booking check for WELCOME10/FIRSTORDER).
  static ({bool allowed, String? reason}) canRedeemPromoCode({
    required String rawCode,
    required Iterable<({String? promoCode, String status})> userBookings,
  }) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return (allowed: true, reason: null);

    final activeOrPast = userBookings.where((b) {
      final st = b.status.trim().toLowerCase();
      return st != 'cancelled' && st != 'refunded';
    });

    if (activeOrPast.any((b) => (b.promoCode ?? '').trim().toUpperCase() == code)) {
      return (allowed: false, reason: 'You have already redeemed promo code $code.');
    }

    const firstBookingOnlyCodes = {'WELCOME10', 'FIRSTORDER'};
    if (firstBookingOnlyCodes.contains(code) &&
        activeOrPast.any((b) {
          final st = b.status.trim().toLowerCase();
          return st == 'active' || st == 'confirmed' || st == 'completed';
        })) {
      return (allowed: false, reason: '$code is only valid on your first paid booking.');
    }

    return (allowed: true, reason: null);
  }

  /// Standard fixed hourly booking slots to avoid overlapping sub-hour collisions.
  static const List<String> standardHourlySlots = [
    '09:00 AM',
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '01:00 PM',
    '02:00 PM',
    '03:00 PM',
    '04:00 PM',
    '05:00 PM',
    '06:00 PM',
    '07:00 PM',
    '08:00 PM',
    '09:00 PM',
  ];

  /// Converts a slot string like `02:00 PM` + date into an exact local [DateTime].
  static DateTime? parseSlotDateTime(DateTime date, String slotLabel) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false).firstMatch(slotLabel.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour < 1 || hour > 12 || minute < 0 || minute > 59) return null;
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  /// Blocks rescheduling once a job is already In Progress, Completed, Cancelled, or Refunded.
  static bool canRescheduleBooking(String? bookingStatus, String? jobStage) {
    final st = (bookingStatus ?? 'Pending').trim().toLowerCase();
    final stage = (jobStage ?? '').trim().toLowerCase();
    if (st == 'cancelled' || st == 'completed' || st == 'refunded') return false;
    if (stage == 'in progress' || stage == 'completed' || stage == 'cancelled') {
      return false;
    }
    return true;
  }

  /// Returns true only if the chosen booking date + time slot is strictly in the future.
  static bool isFutureSlot(DateTime scheduledDateTime, {DateTime? now}) {
    return scheduledDateTime.isAfter(now ?? DateTime.now());
  }

  /// Calculates discount rate for booking frequency plans (`Weekly` = 10%, `Monthly` = 15%).
  static double frequencyDiscountRate(String? frequency) {
    final lower = (frequency ?? 'One-Time').trim().toLowerCase();
    if (lower == 'weekly') return 0.10;
    if (lower == 'monthly') return 0.15;
    return 0.0;
  }

  static double calculateFrequencyDiscount({
    required String? frequency,
    required double grossAmount,
  }) {
    final rate = frequencyDiscountRate(frequency);
    if (rate <= 0 || grossAmount <= 0) return 0.0;
    return (grossAmount * rate).roundToDouble();
  }

  /// Formats an hour (0-23) and minute (0-59) into `hh:mm AM/PM` for working hours.
  static String formatWorkingHoursTime(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return '${hour12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }

  /// Validates optional provider working hours; allows blank or `HH:MM AM/PM - HH:MM AM/PM` with end after start.
  static bool isValidWorkingHoursRange(String? timeRange) {
    final raw = (timeRange ?? '').trim();
    if (raw.isEmpty) return true;
    final parts = raw.split('-');
    if (parts.length != 2) return false;
    final refDate = DateTime(2026, 1, 1);
    final start = parseSlotDateTime(refDate, parts[0].trim());
    final end = parseSlotDateTime(refDate, parts[1].trim());
    if (start == null || end == null) return false;
    return end.isAfter(start);
  }

  /// Validates a slot time against optional provider `timeRange` like `09:00 AM - 06:00 PM`.
  static bool isWithinWorkingHours(String? timeRange, DateTime slotDateTime) {
    final raw = (timeRange ?? '').trim();
    if (raw.isEmpty || !raw.contains('-')) return true;

    final parts = raw.split('-');
    if (parts.length < 2) return true;
    final start = parseSlotDateTime(slotDateTime, parts[0].trim());
    final end = parseSlotDateTime(slotDateTime, parts[1].trim());
    if (start == null || end == null || !end.isAfter(start)) return true;

    return !slotDateTime.isBefore(start) && !slotDateTime.isAfter(end);
  }

  static double extractNumericPrice(String rawPrice) {
    final cleaned = rawPrice.replaceAll(',', '');
    final match = RegExp(r'[\d]+(?:\.\d+)?').firstMatch(cleaned);
    return double.tryParse(match?.group(0) ?? '0') ?? 0.0;
  }

  /// Platform-wide default commission rate deducted for Admin (10%).
  static const double platformCommissionRate = 0.10;

  /// Validates payment method reference in multi-service Cart checkout (Mobile Wallet, Luhn Card, or 10-24 char IBAN/Account).
  static String? validateCartPaymentAccount(String method, String input) {
    final cleaned = input.trim();
    if (method == 'JazzCash' || method == 'EasyPaisa') {
      if (!isValidMobileWallet(cleaned)) {
        return 'Enter a valid 11-digit $method number (03XXXXXXXXX).';
      }
      return null;
    }
    if (method == 'Credit/Debit Card') {
      if (!isValidCardNumber(cleaned)) {
        return 'Enter a valid 13-19 digit card number.';
      }
      return null;
    }
    if (!isValidAccountNumber(cleaned)) {
      return 'Enter a valid 10-24 character Bank Account / IBAN.';
    }
    return null;
  }

  /// Determines whether cancelling a booking legitimately qualifies for a refund request.
  /// Excludes unpaid `Confirmed` bookings and uncollected `Cash on Service` commitments.
  static bool isPaidBookingForRefund({
    required String? paymentStatus,
    required String? paymentMethod,
    required String? bookingStatus,
  }) {
    final pay = (paymentStatus ?? '').trim().toLowerCase();
    final method = (paymentMethod ?? '').trim().toLowerCase();
    final status = (bookingStatus ?? '').trim().toLowerCase();
    if (pay == 'paid') {
      if (method == 'cash on service' && status != 'completed') return false;
      return true;
    }
    if (status == 'active' && method != 'cash on service' && pay != 'pending cash') {
      return true;
    }
    return false;
  }

  /// Splits gross booking payment into 10% Admin commission and 90% Provider net earning.
  static ({double gross, double adminFee, double providerNet}) calculateCommissionSplit(
    double grossAmount, {
    double rate = platformCommissionRate,
  }) {
    if (grossAmount <= 0) {
      return (gross: 0.0, adminFee: 0.0, providerNet: 0.0);
    }
    final fee = double.parse((grossAmount * rate).toStringAsFixed(2));
    final net = double.parse((grossAmount - fee).toStringAsFixed(2));
    return (gross: grossAmount, adminFee: fee, providerNet: net);
  }

  /// Calculates Provider net earnings (90% after 10% platform commission), excluding Ad Boost expenses and deducting refunds.
  static double calculateProviderEarnings(
    Iterable<({String title, String amount, String userId, String? providerId, String status, double? providerEarning})> transactions,
    String providerUid,
  ) {
    double total = 0;
    for (final t in transactions) {
      final isAdExpense = t.userId == providerUid ||
          t.title.toLowerCase().startsWith('ad boost');
      if (isAdExpense || (t.providerId != null && t.providerId != providerUid)) {
        continue;
      }
      final st = t.status.toLowerCase();
      if (st == 'completed') {
        final net = t.providerEarning ??
            calculateCommissionSplit(extractNumericPrice(t.amount)).providerNet;
        total += net;
      } else if (st == 'refunded' && t.title.toLowerCase().startsWith('refund issued:')) {
        final deduct = t.providerEarning ??
            calculateCommissionSplit(extractNumericPrice(t.amount)).providerNet;
        total -= deduct;
      }
    }
    if (total < 0) total = 0;
    return double.parse(total.toStringAsFixed(2));
  }

  static const Map<String, int> _weekdayTokenMap = {
    'mon': DateTime.monday,
    'monday': DateTime.monday,
    'tue': DateTime.tuesday,
    'tues': DateTime.tuesday,
    'tuesday': DateTime.tuesday,
    'wed': DateTime.wednesday,
    'wednesday': DateTime.wednesday,
    'thu': DateTime.thursday,
    'thur': DateTime.thursday,
    'thurs': DateTime.thursday,
    'thursday': DateTime.thursday,
    'fri': DateTime.friday,
    'friday': DateTime.friday,
    'sat': DateTime.saturday,
    'saturday': DateTime.saturday,
    'sun': DateTime.sunday,
    'sunday': DateTime.sunday,
  };

  /// Validates whether [slotDate] falls on one of the provider's configured [availableDays]
  /// (e.g. `"Mon-Fri"`, `"Mon, Wed, Fri"`, `"All Days"`, or `"dd/MM/yyyy"` Available From Date).
  static bool isWithinAvailableDays(String? availableDays, DateTime slotDate) {
    final raw = (availableDays ?? '').trim().toLowerCase();
    if (raw.isEmpty ||
        raw.contains('all') ||
        raw.contains('daily') ||
        raw.contains('every') ||
        raw.contains('24/7')) {
      return true;
    }

    final dateMatch = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(raw);
    if (dateMatch != null) {
      final d = int.tryParse(dateMatch.group(1)!);
      final m = int.tryParse(dateMatch.group(2)!);
      final y = int.tryParse(dateMatch.group(3)!);
      if (d != null && m != null && y != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        final startFrom = DateTime(y, m, d);
        final slotDay = DateTime(slotDate.year, slotDate.month, slotDate.day);
        return !slotDay.isBefore(startFrom);
      }
    }

    final allowed = <int>{};
    for (final segment in raw.split(RegExp(r'[,/&]+'))) {
      final part = segment.trim();
      if (part.isEmpty) continue;
      if (part.contains('-')) {
        final bounds = part.split('-').map((e) => e.trim()).toList();
        if (bounds.length >= 2) {
          final start = _weekdayTokenMap[bounds.first];
          final end = _weekdayTokenMap[bounds.last];
          if (start != null && end != null) {
            var cur = start;
            for (var i = 0; i < 7; i++) {
              allowed.add(cur);
              if (cur == end) break;
              cur = cur == 7 ? 1 : cur + 1;
            }
            continue;
          }
        }
      }
      for (final word in part.split(RegExp(r'\s+'))) {
        final day = _weekdayTokenMap[word];
        if (day != null) allowed.add(day);
      }
    }

    if (allowed.isEmpty) return true;
    return allowed.contains(slotDate.weekday);
  }

  /// Generates recurring booking dates (`Weekly` = 4 weekly visits, `Monthly` = 3 monthly visits, `One-Time` = 1).
  static List<DateTime> generateRecurringDates({
    required DateTime firstDate,
    required String? frequency,
  }) {
    final normalized = (frequency ?? 'One-Time').trim().toLowerCase();
    final base = DateTime(firstDate.year, firstDate.month, firstDate.day);
    if (normalized == 'weekly') {
      return List<DateTime>.generate(4, (i) => base.add(Duration(days: i * 7)));
    }
    if (normalized == 'monthly') {
      return List<DateTime>.generate(3, (i) {
        final targetMonth = base.month + i;
        final year = base.year + (targetMonth - 1) ~/ 12;
        final month = ((targetMonth - 1) % 12) + 1;
        final maxDayInMonth = DateTime(year, month + 1, 0).day;
        final day = base.day > maxDayInMonth ? maxDayInMonth : base.day;
        return DateTime(year, month, day);
      });
    }
    return [base];
  }

  /// Computes great-circle distance in kilometers between two GPS points using the Haversine formula.
  static double haversineDistanceKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    double toRad(double deg) => deg * math.pi / 180.0;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return double.parse((earthRadiusKm * c).toStringAsFixed(2));
  }

  /// Compares semantic versions (`"1.0.0"` vs `"1.2.0"`), returning true if [current] < [minimum].
  static bool isVersionLower(String current, String minimum) {
    List<int> parseParts(String v) {
      final clean = v.split('+').first.trim();
      final parts = clean.split('.');
      return [
        for (var i = 0; i < 3; i++)
          i < parts.length ? (int.tryParse(parts[i].replaceAll(RegExp(r'\D'), '')) ?? 0) : 0,
      ];
    }

    final a = parseParts(current);
    final b = parseParts(minimum);
    for (var i = 0; i < 3; i++) {
      if (a[i] < b[i]) return true;
      if (a[i] > b[i]) return false;
    }
    return false;
  }
}

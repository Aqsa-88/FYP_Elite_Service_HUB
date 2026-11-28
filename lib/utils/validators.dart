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

  static double extractNumericPrice(String rawPrice) {
    final cleaned = rawPrice.replaceAll(',', '');
    final match = RegExp(r'[\d]+(?:\.\d+)?').firstMatch(cleaned);
    return double.tryParse(match?.group(0) ?? '0') ?? 0.0;
  }

  /// Calculates Provider net earnings excluding Ad Boost expenses (where userId == providerId)
  static double calculateProviderEarnings(
    Iterable<({String title, String amount, String userId, String? providerId, String status})> transactions,
    String providerUid,
  ) {
    double total = 0;
    for (final t in transactions) {
      final isAdExpense = t.userId == providerUid ||
          t.title.toLowerCase().startsWith('ad boost');
      final isCompleted = t.status.toLowerCase() == 'completed';
      if (!isAdExpense && isCompleted && (t.providerId == null || t.providerId == providerUid)) {
        total += extractNumericPrice(t.amount);
      }
    }
    return total;
  }
}

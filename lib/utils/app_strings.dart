import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'urdu_translations.dart';

/// Persistent app language controller (`en` English / `ur` Urdu with automatic RTL direction).
class LocaleController {
  LocaleController._();

  static const String _prefKey = 'app_locale_code';
  static final ValueNotifier<Locale> locale = ValueNotifier<Locale>(
    const Locale('en'),
  );

  static bool get isUrdu => locale.value.languageCode == 'ur';

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_prefKey) ?? 'en';
      locale.value = Locale(code == 'ur' ? 'ur' : 'en');
    } catch (_) {
      locale.value = const Locale('en');
    }
  }

  static Future<void> setLanguage(String code) async {
    final normalized = code == 'ur' ? 'ur' : 'en';
    locale.value = Locale(normalized);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, normalized);
    } catch (_) {}
  }

  static Future<void> toggleLanguage() async {
    await setLanguage(isUrdu ? 'en' : 'ur');
  }
}

/// Inherited notifier wrapping [MaterialApp] so descendants using `context.tx(...)`
/// immediately rebuild with live English/Urdu text and RTL directionality when toggled.
class AppLocaleScope extends InheritedNotifier<ValueNotifier<Locale>> {
  const AppLocaleScope({
    super.key,
    required ValueNotifier<Locale> notifier,
    required super.child,
  }) : super(notifier: notifier);

  static bool isUrduOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    if (scope != null) {
      return scope.notifier?.value.languageCode == 'ur';
    }
    return LocaleController.isUrdu;
  }
}

/// Bilingual string resolver supporting both key lookup (`tr`) and reactive UI label translation (`tx`).
class AppStrings {
  AppStrings._();

  static const Map<String, String> _englishKeyDefaults = {
    'language_title': 'App Language',
    'language_sub': 'Switch between English & Urdu (RTL)',
    'language_badge': 'English',
    'welcome': 'Welcome',
    'featured_services': 'Featured Services',
    'active_booking': 'Active Booking',
    'profile': 'Profile',
    'home': 'Home',
    'bookings': 'Bookings',
    'messages': 'Messages',
    'cart': 'Service Cart',
    'add_to_cart': 'Add to Cart',
    'book_now': 'Book Now',
    'checkout_cart': 'Checkout All Services',
    'empty_cart': 'Your service cart is empty',
    'digital_invoice': 'Digital Invoice',
    'download_pdf': 'Save PDF',
    'copy': 'Copy',
    'services_listing': 'Services Listing',
    'near_me': 'Near Me',
    'all_distances': 'All Areas',
    'update_required': 'App Update Required',
    'maintenance_title': 'Scheduled Maintenance',
    'recurring_preview': 'Auto-Scheduled Visits',
    'save': 'Save',
    'cancel': 'Cancel',
  };

  /// Non-reactive key/label translator (useful inside callbacks or stateless helpers).
  static String tr(String keyOrText, {String? languageCode}) {
    final code = languageCode ?? LocaleController.locale.value.languageCode;
    if (code == 'ur') {
      return translatePhraseToUrdu(keyOrText);
    }
    return _englishKeyDefaults[keyOrText] ?? keyOrText;
  }

  /// Reactive context-aware translator: subscribes the calling widget to [AppLocaleScope].
  static String tx(BuildContext context, String keyOrText) {
    final ur = AppLocaleScope.isUrduOf(context);
    return tr(keyOrText, languageCode: ur ? 'ur' : 'en');
  }
}

extension AppLocalizationContextExt on BuildContext {
  String tx(String keyOrText) => AppStrings.tx(this, keyOrText);
  bool get isUrdu => AppLocaleScope.isUrduOf(this);
}

/// Reusable Profile / Settings toggle card for switching between English (LTR) and Urdu (RTL).
class LanguagePreferenceTile extends StatelessWidget {
  const LanguagePreferenceTile({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LocaleController.locale,
      builder: (context, currentLocale, _) {
        final isUr = currentLocale.languageCode == 'ur';
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Material(
            color: AppTheme.surfaceColor(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: AppTheme.borderColor(context)),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFF00675B).withValues(alpha: 0.12),
                child: const Icon(Icons.translate_rounded, color: Color(0xFF00675B), size: 20),
              ),
              title: Text(
                AppStrings.tr('language_title', languageCode: currentLocale.languageCode),
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5),
              ),
              subtitle: Text(
                AppStrings.tr('language_sub', languageCode: currentLocale.languageCode),
                style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.mutedTextColor(context)),
              ),
              trailing: ChoiceChip(
                label: Text(
                  isUr ? 'اردو (RTL)' : 'English',
                  style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                selected: true,
                selectedColor: AppTheme.mintSurfaceColor(context),
                onSelected: (_) => LocaleController.toggleLanguage(),
              ),
              onTap: () => LocaleController.toggleLanguage(),
            ),
          ),
        );
      },
    );
  }
}

/// Compact language chip pill suited for Auth / Welcome / AppBar toolbars.
class CompactLanguageChip extends StatelessWidget {
  const CompactLanguageChip({super.key});

  @override
  Widget build(BuildContext context) {
    final isUr = AppLocaleScope.isUrduOf(context);
    return ActionChip(
      avatar: const Icon(Icons.translate_rounded, size: 15, color: AppColors.primary),
      label: Text(
        isUr ? 'EN' : 'اردو',
        style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
      onPressed: () => LocaleController.toggleLanguage(),
    );
  }
}

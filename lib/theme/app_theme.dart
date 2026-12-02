import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_strings.dart';

/// Persists and broadcasts the user's selected ThemeMode.
/// Defaults to Light Theme so OS Dark Mode never overrides light-first screens unexpectedly.
class ThemeController {
  static const String _prefKey = 'app_theme_mode';
  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(ThemeMode.light);

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'dark') {
        mode.value = ThemeMode.dark;
      } else {
        mode.value = ThemeMode.light;
      }
    } catch (_) {
      mode.value = ThemeMode.light;
    }
  }

  static Future<void> toggleTheme() async {
    final next = mode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await setTheme(next);
  }

  static Future<void> setTheme(ThemeMode next) async {
    mode.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, next == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {}
  }

  static bool get isDarkActive => mode.value == ThemeMode.dark;
}

/// Shared brand palette mirrored between the Flutter app and Web Admin Portal.
class AppColors {
  static const Color primary = Color(0xFF00675B);
  static const Color primaryDark = Color(0xFF1B5E57);
  static const Color primaryLight = Color(0xFF14B8A6);
  static const Color mintSoft = Color(0xFFCAEEEF);
  static const Color mintSurface = Color(0xFFEAF7F7);
  static const Color canvas = Color(0xFFF7FAFA);
  static const Color card = Colors.white;
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color darkScaffold = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkCanvas = Color(0xFF162032);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
}

/// Centralized Typography, Material 3 ThemeData, and Smooth Route Transitions.
class AppTheme {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color scaffoldColor(BuildContext context) =>
      isDark(context) ? AppColors.darkScaffold : AppColors.card;

  static Color surfaceColor(BuildContext context) =>
      isDark(context) ? AppColors.darkSurface : AppColors.card;

  static Color canvasColor(BuildContext context) =>
      isDark(context) ? AppColors.darkCanvas : AppColors.canvas;

  static Color borderColor(BuildContext context) =>
      isDark(context) ? AppColors.darkBorder : AppColors.border;

  static Color textColor(BuildContext context) =>
      isDark(context) ? AppColors.darkTextPrimary : AppColors.textPrimary;

  static Color mutedTextColor(BuildContext context) =>
      isDark(context) ? AppColors.darkTextMuted : AppColors.textMuted;

  static Color mintSurfaceColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF134E4A) : AppColors.mintSurface;

  static Color accentColor(BuildContext context) =>
      isDark(context) ? AppColors.primaryLight : AppColors.primary;

  static Color successSurfaceColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF064E3B) : const Color(0xFFF0FDF4);

  static Color successTextColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF6EE7B7) : const Color(0xFF166534);

  static Color successBorderColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF10B981) : const Color(0xFF86EFAC);

  static Color warningSurfaceColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF451A03) : const Color(0xFFFEF3C7);

  static Color warningTextColor(BuildContext context) =>
      isDark(context) ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

  static Color warningSubTextColor(BuildContext context) =>
      isDark(context) ? const Color(0xFFFDE68A) : const Color(0xFF78350F);

  static Color chipBgColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

  static TextStyle headingStyle({double size = 18, Color? color}) =>
      GoogleFonts.poppins(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.2,
      );

  static TextStyle sectionTitleStyle({Color? color}) =>
      GoogleFonts.poppins(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle bodyStyle({double size = 13.5, Color? color, FontWeight weight = FontWeight.w400}) =>
      GoogleFonts.poppins(
        fontSize: size,
        fontWeight: weight,
        color: color,
      );

  static PreferredSizeWidget buildAppBar(
    BuildContext context, {
    required String title,
    bool showBack = true,
    List<Widget>? actions,
    bool centerTitle = false,
  }) {
    final dark = isDark(context);
    final bg = dark ? AppColors.darkSurface : AppColors.card;
    final fg = dark ? AppColors.darkTextPrimary : AppColors.textPrimary;

    return AppBar(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: centerTitle,
      automaticallyImplyLeading: false,
      leading: showBack
          ? IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: fg),
              onPressed: () => Navigator.maybePop(context),
            )
          : null,
      title: Text(AppStrings.tx(context, title), style: headingStyle(size: 18, color: fg)),
      actions: actions,
    );
  }

  static ThemeData get lightTheme {
    final baseText = GoogleFonts.poppinsTextTheme();
    final transition = _FadeSlidePageTransitionsBuilder();
    return ThemeData(
      useMaterial3: true,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.card,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.primaryDark,
        surface: AppColors.card,
        error: AppColors.danger,
      ),
      textTheme: baseText
          .copyWith(
            headlineMedium: baseText.headlineMedium?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
            headlineSmall: baseText.headlineSmall?.copyWith(fontSize: 17.5, fontWeight: FontWeight.w700),
            titleLarge: baseText.titleLarge?.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700),
            titleMedium: baseText.titleMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
            titleSmall: baseText.titleSmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
            bodyLarge: baseText.bodyLarge?.copyWith(fontSize: 13.5),
            bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 13),
            bodySmall: baseText.bodySmall?.copyWith(fontSize: 11.5),
          )
          .apply(
            bodyColor: AppColors.textPrimary,
            displayColor: AppColors.textPrimary,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 20),
        titleTextStyle: headingStyle(size: 18, color: AppColors.textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          textStyle: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.3),
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: headingStyle(size: 16.5, color: AppColors.textPrimary),
        contentTextStyle: bodyStyle(size: 13, color: AppColors.textMuted),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.canvas,
        hintStyle: GoogleFonts.poppins(fontSize: 13.5, color: AppColors.textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentTextStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: transition,
          TargetPlatform.iOS: transition,
          TargetPlatform.windows: transition,
          TargetPlatform.macOS: transition,
          TargetPlatform.linux: transition,
        },
      ),
    );
  }

  static ThemeData get darkTheme {
    final baseText = GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme);
    final transition = _FadeSlidePageTransitionsBuilder();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.primaryLight,
      scaffoldBackgroundColor: AppColors.darkScaffold,
      dividerColor: AppColors.darkBorder,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryLight,
        secondary: Color(0xFF2DD4BF),
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkTextPrimary,
        error: AppColors.danger,
      ),
      textTheme: baseText
          .copyWith(
            headlineMedium: baseText.headlineMedium?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
            headlineSmall: baseText.headlineSmall?.copyWith(fontSize: 17.5, fontWeight: FontWeight.w700),
            titleLarge: baseText.titleLarge?.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700),
            titleMedium: baseText.titleMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
            titleSmall: baseText.titleSmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
            bodyLarge: baseText.bodyLarge?.copyWith(fontSize: 13.5),
            bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 13),
            bodySmall: baseText.bodySmall?.copyWith(fontSize: 11.5),
          )
          .apply(
            bodyColor: AppColors.darkTextPrimary,
            displayColor: AppColors.darkTextPrimary,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.darkTextPrimary,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.darkTextPrimary, size: 20),
        titleTextStyle: headingStyle(size: 18, color: AppColors.darkTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.darkBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: headingStyle(size: 16.5, color: AppColors.darkTextPrimary),
        contentTextStyle: bodyStyle(size: 13, color: AppColors.darkTextMuted),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryLight,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          textStyle: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryLight,
          side: const BorderSide(color: AppColors.primaryLight, width: 1.3),
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryLight,
          textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkCanvas,
        hintStyle: GoogleFonts.poppins(fontSize: 13.5, color: AppColors.darkTextMuted),
        labelStyle: GoogleFonts.poppins(fontSize: 13.5, color: AppColors.darkTextMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentTextStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: transition,
          TargetPlatform.iOS: transition,
          TargetPlatform.windows: transition,
          TargetPlatform.macOS: transition,
          TargetPlatform.linux: transition,
        },
      ),
    );
  }
}

class _FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0.03, 0), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

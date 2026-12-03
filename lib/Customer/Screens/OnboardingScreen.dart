import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _slides = [
    {
      'icon': Icons.home_repair_service_rounded,
      'title': 'Find Verified Professionals',
      'titleUrdu': 'قابل اعتماد ماہرین تلاش کریں',
      'description':
          'Browse top-rated electricians, plumbers, home cleaners, and appliance technicians in your local area with 100% verified identities.',
      'color': const Color(0xFF00675B),
      'badge': 'Verified Partners',
    },
    {
      'icon': Icons.calendar_month_rounded,
      'title': 'Instant Real-Time Booking',
      'titleUrdu': 'فوری اور آسان بکنگ',
      'description':
          'Choose your preferred date and hourly slot. Get instant confirmation without endless calling or waiting.',
      'color': const Color(0xFF0F766E),
      'badge': 'Flexible Slots',
    },
    {
      'icon': Icons.verified_user_rounded,
      'title': 'Safe Payments & Guarantees',
      'titleUrdu': 'محفوظ ادائیگی اور مکمل گارنٹی',
      'description':
          'Pay with JazzCash, EasyPaisa, Bank Raast, Card, or Cash on Service. Backed by dedicated dispute mediation and free re-service support.',
      'color': const Color(0xFF065F46),
      'badge': '100% Secure',
    },
  ];

  Future<void> _completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('seen_onboarding', true);
    } catch (_) {
      // Storage unavailable on restricted web/device contexts; still proceed.
    }
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/homescreen');
    }
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppBar(
        backgroundColor: AppTheme.scaffoldColor(context),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: AppTheme.textColor(context),
            ),
            onPressed: () => ThemeController.toggleTheme(),
          ),
          TextButton(
            onPressed: _completeOnboarding,
            child: Text(
              'Skip',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedTextColor(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final item = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: (item['color'] as Color).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item['badge'] as String,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: item['color'] as Color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: (item['color'] as Color).withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: (item['color'] as Color).withValues(alpha: 0.2),
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              item['icon'] as IconData,
                              size: 72,
                              color: item['color'] as Color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          item['title'] as String,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A),
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item['titleUrdu'] as String,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppColors.primaryLight : item['color'] as Color,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          item['description'] as String,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            color: AppTheme.mutedTextColor(context),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? AppColors.primary
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  AnimatedButton(
                    onPressed: _nextPage,
                    text: _currentPage == _slides.length - 1
                        ? 'Get Started / شروع کریں'
                        : 'Continue',
                    color: AppColors.primary,
                    height: 52,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

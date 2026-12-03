import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:elite_services_hub/services/infra_readiness_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/app_strings.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _navTimer;
  late final List<({double size, double topFactor, double leftFactor})> _bubbles;

  @override
  void initState() {
    super.initState();

    final rng = Random(42);
    _bubbles = List.generate(
      14,
      (_) => (
        size: 60.0 + rng.nextInt(60),
        topFactor: rng.nextDouble(),
        leftFactor: rng.nextDouble(),
      ),
    );

    // 1. Animation Controller for moving bubbles
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    // 2. Navigation Logic (Auth & Role Check)
    _navTimer = Timer(const Duration(seconds: 4), _checkAuthAndNavigate);
  }

  Future<void> _checkAuthAndNavigate() async {
    final gate = await InfraReadinessService().fetchAppConfigGate();
    if (gate.blocked && mounted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
          canPop: false,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(
              gate.maintenanceMode
                  ? AppStrings.tr('maintenance_title')
                  : AppStrings.tr('update_required'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(gate.message),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _checkAuthAndNavigate();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (mounted) {
      if (user != null) {
        // User is logged in, check role
        try {
          final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
          if (doc.exists && doc.data() != null) {
            final data = doc.data()!;
            if (data['isSuspended'] == true) {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
              return;
            }
            final role = (data['role'] ?? '').toString().trim().toLowerCase();
            if (role == 'customer') {
              Navigator.pushReplacementNamed(context, '/Customerdashboard');
            } else if (role == 'service provider' ||
                role == 'serviceprovider' ||
                role == 'service_provider' ||
                role == 'provider') {
              Navigator.pushReplacementNamed(context, '/home'); // Provider Dashboard
            } else if (role == 'admin') {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            } else {
               // Unknown role or incomplete setup
               await _navigateToHomeOrOnboarding();
            }
          } else {
             // User doc missing
             await _navigateToHomeOrOnboarding();
          }
        } catch (e) {
          debugPrint("Error fetching user role: $e");
          await _navigateToHomeOrOnboarding();
        }
      } else {
        // Not logged in
        await _navigateToHomeOrOnboarding();
      }
    }
  }

  Future<void> _navigateToHomeOrOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getBool('seen_onboarding') ?? false;
      if (!seen && mounted) {
        Navigator.pushReplacementNamed(context, '/onboarding');
        return;
      }
    } catch (_) {}
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/homescreen');
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      body: Stack(
        children: [
          // Moving Bubbles Layer
          ...List.generate(14, (index) => _buildFloatingBubble(index)),

          // Main Content Layer
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF76CFD2).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.handyman_rounded,
                    size: 80,
                    color: Color(0xFF76CFD2),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Elite Services Hub',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textColor(context),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Expert Solutions • At Your Doorstep',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Bottom Loading (Included as per new design request)
          const Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF76CFD2)),
                strokeWidth: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Floating Bubble Widget with precomputed stable layout offsets
  Widget _buildFloatingBubble(int index) {
    final spec = _bubbles[index];
    final size = spec.size;
    final startTop = spec.topFactor * MediaQuery.of(context).size.height;
    final startLeft = spec.leftFactor * MediaQuery.of(context).size.width;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Simple math for floating movement
        double t = _controller.value;
        double shiftY = sin(t * 2 * pi + index) * 80;
        double shiftX = cos(t * 2 * pi + index) * 50;

        return Positioned(
          top: startTop + shiftY,
          left: startLeft + shiftX,
          child: Opacity(
            opacity: 0.15,
            child: Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                color: Color(0xFF76CFD2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  "ELITE SERVICES HUB",
                  style: TextStyle(
                    fontSize: size * 0.2,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

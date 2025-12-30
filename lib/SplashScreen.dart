import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'HomeScreen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();

    // 1. Animation Controller for moving bubbles
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    // 2. Navigation Logic (Exact 4 seconds)
    // Navigator.pushReplacement use kiya hai taake user wapas Splash pe na aa sakay
    Future.delayed(const Duration(seconds: 7), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Pure White Background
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
                const Text(
                  'Elite Services Hub',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2D3436),
                    letterSpacing: 1.5,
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

          // Bottom Loading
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

  // Floating Bubble Widget with Text/Icon
  Widget _buildFloatingBubble(int index) {
    final random = Random();
    // Random positions and sizes
    double size = 60.0 + random.nextInt(60);
    double startTop = random.nextDouble() * MediaQuery.of(context).size.height;
    double startLeft = random.nextDouble() * MediaQuery.of(context).size.width;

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
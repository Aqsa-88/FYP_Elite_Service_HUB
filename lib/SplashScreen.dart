// lib/screens/splash_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';

import 'HomeScreen.dart'; // Import your main screen

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Use a timer to navigate to the next screen after 3 seconds
    Timer(
      const Duration(seconds: 3),
          () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          // Replace MessageListScreen with your app's main screen
          builder: (context) => const HomeScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use the theme's primary color or a custom color
      backgroundColor: const Color(0xFF76CFD2),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Placeholder for your app logo or icon
            const Icon(Icons.handyman_outlined, size: 100, color: Colors.white),
            const SizedBox(height: 20),
            // Your app's name
            const Text(
              'Elite Services Hub',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 50),
            // A loading indicator for a better user experience
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

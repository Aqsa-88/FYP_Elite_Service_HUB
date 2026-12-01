import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/services/auth_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';

/// Displays an unverified-email alert banner with status reload and a 60s resend cooldown.
class EmailVerificationBanner extends StatefulWidget {
  final EdgeInsetsGeometry margin;
  const EmailVerificationBanner({
    super.key,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  @override
  State<EmailVerificationBanner> createState() => _EmailVerificationBannerState();
}

class _EmailVerificationBannerState extends State<EmailVerificationBanner> {
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  bool _checking = false;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: widget.margin,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.warningSurfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade400),
      ),
      child: Row(
        children: [
          Icon(Icons.mark_email_unread_outlined, color: AppTheme.warningTextColor(context), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Email Unverified",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                    color: AppTheme.warningTextColor(context),
                  ),
                ),
                Text(
                  "Verify your email to secure your account recovery.",
                  style: TextStyle(fontSize: 11, color: AppTheme.warningSubTextColor(context)),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _checking
                ? null
                : () async {
                    setState(() => _checking = true);
                    try {
                      final ok = await AuthService().refreshEmailVerificationStatus();
                      if (context.mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok
                              ? "Email verified! Thank you."
                              : "Not verified yet. Please click the link in your email."),
                        ));
                      }
                    } finally {
                      if (mounted) setState(() => _checking = false);
                    }
                  },
            child: Text(
              _checking ? "..." : "Check",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: _cooldownSeconds > 0
                ? null
                : () async {
                    try {
                      await AuthService().resendEmailVerification();
                      _startCooldown();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text("Verification email sent! Check your inbox/spam folder."),
                        ));
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Error: $e")),
                        );
                      }
                    }
                  },
            child: Text(
              _cooldownSeconds > 0 ? "${_cooldownSeconds}s" : "Resend",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/auth_service.dart'; // Import the new service
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService(); // Instance of AuthService
  
  bool _obscurePassword = true; 
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Authenticate using Firebase Auth (retry with trimmed password only if raw password had accidental edge spaces)
      UserCredential userCredential;
      try {
        userCredential = await _authService.signIn(
          email: email,
          password: password,
        );
      } catch (firstErr) {
        if (password != password.trim() && password.trim().isNotEmpty) {
          userCredential = await _authService.signIn(
            email: email,
            password: password.trim(),
          );
        } else {
          rethrow;
        }
      }

      // 2. Single atomic Firestore profile check (role + suspension + missing-doc recovery)
      final uid = userCredential.user!.uid;
      final profile = await _authService.fetchProfileState(uid);

      if (!mounted) return;

      if (profile.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load account profile: ${profile.error}'),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }

      if (profile.data == null) {
        Navigator.pushReplacementNamed(
          context,
          '/select_role',
          arguments: {
            'completeProfileOnly': true,
            'uid': uid,
            'email': userCredential.user?.email ?? email,
            'name': userCredential.user?.displayName ?? '',
          },
        );
        return;
      }

      if (profile.isSuspended) {
        await _authService.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your account has been suspended by Admin.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final normalizedRole = profile.normalizedRole;
      if (normalizedRole == 'customer') {
        Navigator.pushNamedAndRemoveUntil(
            context, '/Customerdashboard', (route) => false);
      } else if (normalizedRole == 'serviceprovider') {
        Navigator.pushNamedAndRemoveUntil(
            context, '/home', (route) => false);
      } else if (normalizedRole == 'admin') {
        await _authService.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin accounts use the Web Admin Panel.'),
            ),
          );
        }
      } else {
        Navigator.pushReplacementNamed(
          context,
          '/select_role',
          arguments: {
            'completeProfileOnly': true,
            'uid': uid,
            'email': userCredential.user?.email ?? email,
            'name': userCredential.user?.displayName ?? '',
          },
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        // Remove "Exception: " prefix if present from custom throws
        if (errorMessage.startsWith("Exception: ")) {
          errorMessage = errorMessage.substring(11);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fgColor = AppTheme.textColor(context);
    final isDark = AppTheme.isDark(context);
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6, right: 12),
                          child: IconButton(
                            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
                            icon: Icon(
                              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                              color: fgColor,
                            ),
                            onPressed: () => ThemeController.toggleTheme(),
                          ),
                        ),
                      ),

                      // Login Illustration
                      Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/images/ee.png',
                                height: 220,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(height: 220, color: Colors.grey[200]),
                              ),
                            ),
                            Container(
                              height: 165,
                              decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFCAEEEF).withOpacity(0.75),
                                    blurRadius: 18,
                                    spreadRadius: 28,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/images/login.png',
                                height: 165,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) => const SizedBox(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Login Title + Language Switcher
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              context.tx('Login'),
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: fgColor,
                              ),
                            ),
                            const CompactLanguageChip(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: AutofillGroup(
                      child: Column(
                        children: [
                          // Email TextField
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email, AutofillHints.username],
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textColor(context),
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppTheme.mintSurfaceColor(context),
                              hintText: context.tx('Email address'),
                              hintStyle: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context), fontSize: 13.5),
                              prefixIcon: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Image.asset(
                                  'assets/images/mark_email_unread.png',
                                  height: 20,
                                  color: AppTheme.isDark(context) ? AppColors.darkTextMuted : null,
                                  errorBuilder: (context, error, stackTrace) => Icon(Icons.email, color: AppTheme.mutedTextColor(context), size: 20),
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 15,
                                horizontal: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: const BorderSide(color: Color(0xFF00675B), width: 1.5),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Password TextField
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) {
                              if (!_isLoading) _login();
                            },
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textColor(context),
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppTheme.mintSurfaceColor(context),
                              hintText: context.tx('Password'),
                              hintStyle: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context), fontSize: 13.5),
                              prefixIcon: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Image.asset(
                                  'assets/images/Lock.png',
                                  height: 20,
                                  color: AppTheme.isDark(context) ? AppColors.darkTextMuted : null,
                                  errorBuilder: (context, error, stackTrace) => Icon(Icons.lock, color: AppTheme.mutedTextColor(context), size: 20),
                                ),
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: AppTheme.mutedTextColor(context),
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 15,
                                horizontal: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: const BorderSide(color: Color(0xFF00675B), width: 1.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Forgot Password
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: TextButton(
                        onPressed: () {
                          AppDialogs.showAnimated(
                            context: context,
                            builder: (_) => _ForgotPasswordDialog(authService: _authService),
                          );
                        },
                        child: Text(
                          context.tx('Forgot password?'),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: AppTheme.textColor(context),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Login Button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: AnimatedButton(
                          onPressed: _isLoading ? null : _login,
                          text: 'Login',
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Signup Prompt
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        context.tx('Do not have an account? '),
                        style: GoogleFonts.poppins(fontSize: 14, color: AppTheme.mutedTextColor(context)),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(context, '/signup');
                        },
                        child: Text(
                          context.tx('Signup'),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  final AuthService authService;
  const _ForgotPasswordDialog({required this.authService});

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final TextEditingController _emailController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: AppColors.mintSurface, shape: BoxShape.circle),
            child: const Icon(Icons.mark_email_read_outlined, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 10),
          Text('Reset Password', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18)),
        ],
      ),
      content: TextField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        style: GoogleFonts.poppins(fontSize: 14),
        decoration: const InputDecoration(
          labelText: 'Enter your registered email',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: GoogleFonts.poppins(color: AppColors.textMuted)),
        ),
        AnimatedButton(
          onPressed: _sending
              ? null
              : () async {
                  final email = _emailController.text.trim();
                  if (email.isEmpty) return;
                  setState(() => _sending = true);
                  try {
                    await widget.authService.sendPasswordResetEmail(email);
                    if (mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Password reset email sent to $email')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      setState(() => _sending = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e')),
                      );
                    }
                  }
                },
          text: _sending ? 'Sending...' : 'Send Link',
          color: AppColors.primary,
          width: 110,
          height: 40,
          fontSize: 13.5,
        ),
      ],
    );
  }
}

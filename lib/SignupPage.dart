import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/theme/app_theme.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _agreeToPrivacyPolicy = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onSignupPressed() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
      return;
    }

    final digitsOnly = phone.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid phone number (at least 10 digits)')),
      );
      return;
    }

    if (!AppValidators.isStrongPassword(password)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be 8+ characters with at least one letter and one number')),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    if (!_agreeToPrivacyPolicy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please agree to the privacy policy')),
      );
      return;
    }
    
     Navigator.pushNamed(
      context,
      '/select_role',
      arguments: {
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),

                  // Illustration Image
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/images/ee.png',
                            height: 210,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(height: 210, color: Colors.grey[200]),
                          ),
                        ),
                        Container(
                          height: 155,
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
                            height: 155,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.image, size: 80),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.tx('Signup'),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                            color: AppTheme.textColor(context),
                          ),
                        ),
                        const CompactLanguageChip(),
                      ],
                    ),
                  ),
              Padding(
                padding: const EdgeInsets.only(left: 24.0, right: 24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 20.0),

                    // USER NAME FIELD
                    _buildTextField(
                      controller: _nameController,
                      hintText: context.tx('User Name'),
                      iconPath: 'assets/images/User.png',
                    ),
                    const SizedBox(height: 16.0),
                    
                    // EMAIL FIELD
                    _buildTextField(
                      controller: _emailController,
                      hintText: context.tx('Email address'),
                      iconPath: 'assets/images/Mail.png',
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: [AutofillHints.email],
                    ),
                    const SizedBox(height: 16.0),

                    // PASSWORD FIELD
                    _buildTextField(
                      controller: _passwordController,
                      hintText: context.tx('Password (min 8 chars, letters & numbers)'),
                      iconPath: 'assets/images/Lock.png',
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: AppTheme.mutedTextColor(context),
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // CONFIRM PASSWORD FIELD
                    _buildTextField(
                      controller: _confirmPasswordController,
                      hintText: context.tx('Confirm Password'),
                      iconPath: 'assets/images/Lock.png',
                      obscureText: _obscureConfirmPassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                          color: AppTheme.mutedTextColor(context),
                        ),
                        onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // PHONE FIELD
                    _buildTextField(
                      controller: _phoneController,
                      hintText: '0300-0000000',
                      iconPath: 'assets/images/Phone.png',
                      keyboardType: TextInputType.phone,
                    ),

                    const SizedBox(height: 16.0),

                    // Privacy Policy
                    Row(
                      children: [
                        Checkbox(
                          value: _agreeToPrivacyPolicy,
                          onChanged: (bool? newValue) {
                            setState(() {
                              _agreeToPrivacyPolicy = newValue!;
                            });
                          },
                          activeColor: const Color(0xFF00675B),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        Expanded(
                          child: Text(
                            context.tx('I agree with the privacy policy'),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: AppTheme.textColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24.0),

                    // Signup Button
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: AnimatedButton(
                          onPressed: _onSignupPressed,
                          text: 'Sign Up',
                          color: const Color(0xFF00675B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // "Already have an account? SignIn"
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          context.tx('Already have an account? '),
                          style: GoogleFonts.poppins(fontSize: 14, color: AppTheme.mutedTextColor(context)),
                        ),
                        GestureDetector(
                          onTap: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushReplacementNamed(context, '/login');
                            }
                          },
                          child: Text(
                            context.tx('Sign In'),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF00675B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required String iconPath,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    Iterable<String>? autofillHints,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      autofillHints: autofillHints,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppTheme.textColor(context),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppTheme.mintSurfaceColor(context),
        hintText: hintText,
        hintStyle: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context), fontSize: 13.5),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: Image.asset(
            iconPath,
            height: 20,
            color: AppTheme.isDark(context) ? AppColors.darkTextMuted : null,
            errorBuilder: (context, error, stackTrace) => Icon(Icons.info, color: AppTheme.mutedTextColor(context), size: 20),
          ),
        ),
        suffixIcon: suffixIcon,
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
    );
  }
}

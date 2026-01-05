import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _agreeToPrivacyPolicy = false;

  void _onSignupPressed() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    if (!_agreeToPrivacyPolicy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please agree to the privacy policy')),
      );
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters')),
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
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: MediaQuery.of(context).padding.top + 10),

              // Illustration Image
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset(
                      'assets/images/ee.png',
                      height: 370,
                      width: 990,
                      fit: BoxFit.fill,
                       errorBuilder: (context, error, stackTrace) => Container(height: 370, color: Colors.grey[200]),
                    ),
                    Container(
                      height: 220,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFCAEEEF).withOpacity(0.8),
                            blurRadius: 20,
                            spreadRadius: 45,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/login.png',
                        height: 220,
                        fit: BoxFit.contain,
                         errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 100),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10.0),
              Padding(
                padding: const EdgeInsets.only(left: 20.0),
                child: Text(
                  'Signup',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 32,
                    color: Colors.black,
                  ),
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
                      hintText: 'User Name',
                      iconPath: 'assets/images/User.png',
                    ),
                    const SizedBox(height: 16.0),
                    
                    // EMAIL FIELD
                    _buildTextField(
                      controller: _emailController,
                      hintText: 'Email address',
                      iconPath: 'assets/images/Mail.png',
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: [AutofillHints.email],
                    ),
                    const SizedBox(height: 16.0),

                    // PASSWORD FIELD
                    _buildTextField(
                      controller: _passwordController,
                      hintText: 'Password',
                      iconPath: 'assets/images/Lock.png',
                      obscureText: true,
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
                            'I agree with the privacy policy',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24.0),

                    // Signup Button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFCAEEEF),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _onSignupPressed,
                      child: Text(
                        'Sign Up',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // "Already have an account? SignIn"
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: GoogleFonts.poppins(fontSize: 14, color: Colors.black54),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                          },
                          child: Text(
                            'Sign In',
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
              const SizedBox(height: 20.0),
              Center(
                child: Container(width: 100, height: 4, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 20.0),
            ],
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
    TextInputType? keyboardType,
    Iterable<String>? autofillHints,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      autofillHints: autofillHints,
      style: GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: Colors.black87,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFFCAEEEF),
        hintText: hintText,
        hintStyle: GoogleFonts.poppins(color: Colors.black54, fontSize: 14),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: Image.asset(
            iconPath,
            height: 22,
            errorBuilder: (context, error, stackTrace) => const Icon(Icons.info, color: Colors.black54),
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 18,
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

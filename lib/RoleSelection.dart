import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

class SelectRolePage extends StatefulWidget {
  const SelectRolePage({super.key});

  @override
  State<SelectRolePage> createState() => _SelectRolePageState();
}

class _SelectRolePageState extends State<SelectRolePage> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  Future<void> _handleRoleSelection(String role) async {
    if (_isLoading) return;
    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    final args = rawArgs is Map<String, dynamic> ? rawArgs : null;
    final signedInUser = FirebaseAuth.instance.currentUser;

    if (args == null && signedInUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter your account details first.')),
        );
        Navigator.pushReplacementNamed(context, '/signup');
      }
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (args?['completeProfileOnly'] == true || (args == null && signedInUser != null)) {
        final uid = args?['uid']?.toString() ?? signedInUser!.uid;
        final email = args?['email']?.toString() ?? (signedInUser?.email ?? '');
        final name = args?['name']?.toString() ?? (signedInUser?.displayName ?? '');
        await _authService.completeExistingUserProfile(
          uid: uid,
          name: name,
          email: email,
          role: role,
        );
      } else {
        final name = args!['name']?.toString() ?? '';
        final email = args['email']?.toString() ?? '';
        final password = args['password']?.toString() ?? '';
        final phone = args['phone']?.toString() ?? '';

        // 1. Create User & Save Data using AuthService
        await _authService.signUp(
          email: email,
          password: password,
          name: name,
          phone: phone,
          role: role,
        );
      }

      // 2. Navigate to respective dashboard
      if (mounted) {
        if (role == 'Customer') {
          Navigator.pushNamedAndRemoveUntil(
              context, '/Customerdashboard', (route) => false);
        } else {
          // Service Provider
          Navigator.pushNamedAndRemoveUntil(
              context, '/home', (route) => false); 
        }
      }
    } catch (e) {
      if (mounted) {
         String errorMessage = e.toString();
        // Remove "Exception: " prefix if present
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
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Images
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
                                errorBuilder: (context, error, stackTrace) => const SizedBox(),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text(
                        'Select Role',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor(context),
                        ),
                      ),

                      const SizedBox(height: 20),

                  // Customer Box
                  _AnimatedRoleCard(
                    onTap: () => _handleRoleSelection('Customer'),
                    color: AppTheme.mintSurfaceColor(context),
                    title: 'Customer',
                    subtitle: 'User Looking to Booking Services',
                    imagePath: 'assets/images/Shoppingbags.png',
                    iconData: Icons.shopping_bag,
                  ),

                  const SizedBox(height: 20),

                  // Service Provider Box
                  _AnimatedRoleCard(
                    onTap: () => _handleRoleSelection('ServiceProvider'),
                    color: AppTheme.mintSurfaceColor(context),
                    title: 'Service Provider',
                    subtitle: 'User Offering Services',
                    imagePath: 'assets/images/User.png',
                    iconData: Icons.person,
                  ),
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

class _AnimatedRoleCard extends StatefulWidget {
  final VoidCallback onTap;
  final Color color;
  final String title;
  final String subtitle;
  final String imagePath;
  final IconData iconData;

  const _AnimatedRoleCard({
    required this.onTap,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.iconData,
  });

  @override
  State<_AnimatedRoleCard> createState() => _AnimatedRoleCardState();
}

class _AnimatedRoleCardState extends State<_AnimatedRoleCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(),
      onTap: () {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                widget.imagePath,
                height: 52,
                width: 52,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(widget.iconData, size: 52, color: AppTheme.mutedTextColor(context)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: GoogleFonts.poppins(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textColor(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: AppTheme.mutedTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

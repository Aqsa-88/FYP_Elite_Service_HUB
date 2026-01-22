import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/auth_service.dart';

class SelectRolePage extends StatefulWidget {
  const SelectRolePage({super.key});

  @override
  State<SelectRolePage> createState() => _SelectRolePageState();
}

class _SelectRolePageState extends State<SelectRolePage> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  Future<void> _handleRoleSelection(String role) async {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (args == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: No signup data found')),
        );
        Navigator.pop(context); // Go back to signup
      }
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final name = args['name'];
      final email = args['email'];
      final password = args['password'];
      final phone = args['phone'];

      // 1. Create User & Save Data using AuthService
      await _authService.signUp(
        email: email,
        password: password,
        name: name,
        phone: phone,
        role: role,
      );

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
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: MediaQuery.of(context).padding.top + 10),

                  // Top Images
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
                            errorBuilder: (context, error, stackTrace) => const SizedBox(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Select Role',
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Customer Box
                  _AnimatedRoleCard(
                    onTap: () => _handleRoleSelection('Customer'),
                    color: const Color(0xFFCAEEEF),
                    title: 'Customer',
                    subtitle: 'User Looking to Booking Services',
                    imagePath: 'assets/images/Shoppingbags.png',
                    iconData: Icons.shopping_bag,
                  ),

                  const SizedBox(height: 20),

                  // Service Provider Box
                  _AnimatedRoleCard(
                    onTap: () => _handleRoleSelection('ServiceProvider'),
                    color: const Color(0xFFCAEEEF),
                    title: 'Service Provider',
                    subtitle: 'User Offering Services',
                    imagePath: 'assets/images/User.png',
                    iconData: Icons.person,
                  ),

                  const SizedBox(height: 50),

                  Center(
                    child: Container(width: 100, height: 4, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2))),
                  ),
                  const SizedBox(height: 20),
                ],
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
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                widget.imagePath,
                height: 60,
                width: 60,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(widget.iconData, size: 60, color: Colors.black54),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.black87,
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

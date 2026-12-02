import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'user_custom_nav_bar.dart'; 
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/promo_wallet_service.dart';
import '../../utils/image_utils.dart';
import '../../widgets/animated_button.dart';
import '../../widgets/profile_security_dialogs.dart';
import '../../widgets/promo_wallet_widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedIndex = 4;
  final AuthService _authService = AuthService();
  bool _isLoading = true;

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  // User data
  String _userName = "User Name";
  String _email = "User@gmail.com";
  String _phoneNumber = "0300-1236549";

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final Color primaryColor = const Color(0xFF00675B);
  final PromoWalletService _promoWalletService = PromoWalletService();
  double _walletBalance = 0.0;
  bool _referralClaimed = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserData() async {
    setState(() => _isLoading = true);

    try {
      final User? user = _authService.currentUser;
      if (user != null) {
        final doc = await _authService.getUserDetails(user.uid);
        if (doc != null) {
          setState(() {
            _userName = doc['name'] ?? "No Name";
            _email = doc['email'] ?? user.email ?? "No Email";
            _phoneNumber = doc['phone'] ?? "No Phone";
            _profileImageUrl = doc['profileImage'];
            _walletBalance = double.tryParse((doc['walletBalance'] ?? 0).toString()) ?? 0.0;
            _referralClaimed = doc['referralClaimed'] == true;
            
            _nameController.text = _userName;
            _emailController.text = _email;
            _phoneController.text = _phoneNumber;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  final FirestoreService _firestoreService = FirestoreService();
  String? _profileImageUrl; // Base64 string

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 70);
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64String = base64Encode(bytes);
        setState(() {
           _profileImageUrl = base64String;
        });
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  void _saveProfile() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Name cannot be empty."), backgroundColor: Colors.red),
      );
      return;
    }
    if (digits.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid phone number (min 10 digits)."), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _firestoreService.updateUserProfile(
        name: name,
        phone: phone,
        base64Image: _profileImageUrl,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile Updated Successfully!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  void _showChangePasswordDialog() {
    ProfileSecurityDialogs.showChangePassword(
      context,
      authService: _authService,
      primaryColor: primaryColor,
    );
  }

  void _showDeleteAccountDialog() {
    ProfileSecurityDialogs.showDeleteAccount(
      context,
      authService: _authService,
    );
  }

  Widget _buildAppVersionBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 20, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.canvasColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF10B981),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Elite Services Hub v1.2.0 • Production Release',
            style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.mutedTextColor(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildReferralCard() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final refCode = uid.length >= 6 ? 'ELITE-${uid.substring(0, 6).toUpperCase()}' : 'ELITE-VIP';

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.successSurfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.successBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.card_giftcard_rounded, color: AppTheme.successTextColor(context), size: 20),
              const SizedBox(width: 8),
              Text(
                'Invite Friends & Earn Rewards',
                style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.successTextColor(context)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Share your referral code. When a friend signs up & books, you both receive PKR 200 platform credit!',
            style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.mutedTextColor(context), height: 1.4),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.successBorderColor(context)),
                ),
                child: Text(
                  refCode,
                  style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.successTextColor(context)),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.copy_rounded, size: 14, color: Colors.white),
                label: Text('Copy Code', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: refCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Referral code copied to clipboard!'),
                      backgroundColor: Color(0xFF16A34A),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
          CustomerWalletClaimRow(
            walletBalance: _walletBalance,
            referralClaimed: _referralClaimed,
            service: _promoWalletService,
            onClaimed: _fetchUserData,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fgColor = AppTheme.textColor(context);
    final isDark = AppTheme.isDark(context);
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(context.tx("Profile"), style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: fgColor)),
        backgroundColor: AppTheme.surfaceColor(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              color: fgColor,
            ),
            onPressed: () => ThemeController.toggleTheme(),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00675B)))
          : SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // --- Profile Header Row (Image + Name + Dropdown) ---
              Row(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Builder(
                      builder: (_) {
                        final avatarImg = ImageUtils.safeImageProvider(_profileImageUrl);
                        return CircleAvatar(
                          radius: 40,
                          backgroundColor: primaryColor.withValues(alpha: 0.1),
                          backgroundImage: avatarImg,
                          child: avatarImg == null
                              ? const Icon(Icons.person, size: 40, color: Color(0xFF00675B))
                              : null,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      _userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  // Dropdown Menu with Password and Phone
                  _buildProfileMenu(),
                ],
              ),

              const SizedBox(height: 40),

              // --- Animated Input Fields ---
              _buildHoverField(_nameController, "User Name", Icons.person),
              _buildHoverField(_emailController, "Email", Icons.email, keyboard: TextInputType.emailAddress, enabled: false),
              _buildHoverField(_passwordController, "Password", Icons.lock, isPassword: true, enabled: false),
              _buildHoverField(_phoneController, "Phone No", Icons.phone, keyboard: TextInputType.phone),

              // --- Location & Coverage Badge (GAP 7) ---
              Container(
                margin: const EdgeInsets.only(top: 4, bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.canvasColor(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined, color: AppTheme.accentColor(context), size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Active Service Area: Lahore, Islamabad, Karachi & Rawalpindi',
                        style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.mutedTextColor(context), fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // --- Theme Appearance Selector ---
              ValueListenableBuilder<ThemeMode>(
                valueListenable: ThemeController.mode,
                builder: (ctx, mode, _) {
                  final darkOn = mode == ThemeMode.dark;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.canvasColor(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderColor(context)),
                    ),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      secondary: Icon(
                        darkOn ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                        color: AppTheme.accentColor(context),
                        size: 20,
                      ),
                      title: Text(
                        context.tx('Dark Theme'),
                        style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textColor(context)),
                      ),
                      subtitle: Text(
                        context.tx(darkOn ? 'Dark slate mode active' : 'Clean Light mode active (Default)'),
                        style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.mutedTextColor(context)),
                      ),
                      value: darkOn,
                      activeColor: AppTheme.accentColor(context),
                      onChanged: (val) => ThemeController.setTheme(val ? ThemeMode.dark : ThemeMode.light),
                    ),
                  );
                },
              ),

              const LanguagePreferenceTile(),

              // --- Referral / Invite Card (GAP 15) ---
              _buildReferralCard(),

              const SizedBox(height: 24),

              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    children: [
                      AnimatedButton(
                        onPressed: _saveProfile,
                        text: "Save Profile",
                        color: primaryColor,
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _showChangePasswordDialog,
                        icon: Icon(Icons.lock_reset, color: primaryColor),
                        label: Text(
                          "Change Password",
                          style: GoogleFonts.poppins(color: primaryColor, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (FirebaseAuth.instance.currentUser?.emailVerified != true)
                        TextButton.icon(
                          onPressed: () async {
                            try {
                              await _authService.resendEmailVerification();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Verification email sent!"), backgroundColor: Colors.green),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.mark_email_unread_outlined, color: Colors.orange),
                          label: Text(
                            "Verify Email",
                            style: GoogleFonts.poppins(color: Colors.orange.shade800, fontWeight: FontWeight.w600),
                          ),
                        ),
                      TextButton.icon(
                        onPressed: _showDeleteAccountDialog,
                        icon: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                        label: Text(
                          "Delete Account",
                          style: GoogleFonts.poppins(color: Colors.red, fontWeight: FontWeight.w600),
                        ),
                      ),
                      // --- App Version & Production Release Banner (GAP 29) ---
                      _buildAppVersionBanner(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
      // bottomNavigationBar hamesha maujood rahegi
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }

  // --- Input Field with Hover Effect ---
  Widget _buildHoverField(TextEditingController controller, String label, IconData icon, {bool isPassword = false, TextInputType keyboard = TextInputType.text, bool enabled = true}) {
    final textCol = AppTheme.textColor(context);
    final accent = AppTheme.accentColor(context);
    return _HoverWrapper(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: TextField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: keyboard,
          enabled: enabled,
          style: GoogleFonts.poppins(fontSize: 13.5, color: textCol),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: GoogleFonts.poppins(fontSize: 13.5, color: AppTheme.mutedTextColor(context)),
            prefixIcon: Icon(icon, color: accent, size: 20),
            filled: true,
            fillColor: AppTheme.surfaceColor(context),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: accent, width: 2), borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
    );
  }

  // --- Dropdown Menu (Arrow at Last) ---
  Widget _buildProfileMenu() {
    final textCol = AppTheme.textColor(context);
    final accent = AppTheme.accentColor(context);
    return PopupMenuButton<String>(
      icon: Icon(Icons.keyboard_arrow_down, color: textCol, size: 30),
      onSelected: (value) {
        if (value == 'logout') {
          _logout();
        } else if (value == 'change_password') {
          _showChangePasswordDialog();
        }
      },
      itemBuilder: (BuildContext context) => [
        PopupMenuItem(
          enabled: false,
          child: Text("Email: $_email", style: GoogleFonts.poppins(color: textCol, fontWeight: FontWeight.w500)),
        ),
        PopupMenuItem(
          enabled: false,
          child: Text("Phone: $_phoneNumber", style: GoogleFonts.poppins(color: textCol)),
        ),
        PopupMenuItem(
          enabled: false,
          child: Row(
            children: [
              Icon(Icons.security, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                "Security: Protected",
                style: GoogleFonts.poppins(color: accent, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'change_password',
          child: Row(
            children: [
              Icon(Icons.lock_reset, color: accent, size: 20),
              const SizedBox(width: 8),
              Text('Change Password', style: GoogleFonts.poppins(color: accent)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              const Icon(Icons.exit_to_app, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              Text('Logout', style: GoogleFonts.poppins(color: Colors.red)),
            ],
          ),
        ),
      ],
    );
  }
}

// --- Hover Logic Wrapper ---
class _HoverWrapper extends StatefulWidget {
  final Widget child;
  const _HoverWrapper({required this.child});
  @override
  State<_HoverWrapper> createState() => _HoverWrapperState();
}

class _HoverWrapperState extends State<_HoverWrapper> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: _isHovered ? (Matrix4.identity()..translate(0, -4, 0)) : Matrix4.identity(),
        child: widget.child,
      ),
    );
  }
}
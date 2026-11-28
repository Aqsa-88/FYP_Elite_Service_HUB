import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'custom_nav_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../widgets/animated_button.dart';
import 'package:google_fonts/google_fonts.dart';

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
  String _password = "********";

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final Color primaryColor = const Color(0xFF00675B);

  @override
  void initState() {
    super.initState();
    _fetchUserData();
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
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Change Password", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Current Password"),
            ),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "New Password (min 6 chars)"),
            ),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Confirm New Password"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () async {
              final cur = currentCtrl.text.trim();
              final next = newCtrl.text.trim();
              final conf = confirmCtrl.text.trim();
              if (cur.isEmpty || next.length < 6 || next != conf) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Check password fields (min 6 chars & must match).")),
                );
                return;
              }
              try {
                await _authService.changePassword(currentPassword: cur, newPassword: next);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Password updated successfully!"), backgroundColor: Colors.green),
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
            child: const Text("Update", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Delete Account", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.red)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Enter your current password to permanently delete your account. This cannot be undone.",
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Current Password"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final pwd = passCtrl.text.trim();
              if (pwd.isEmpty) return;
              try {
                await _authService.deleteAccount(currentPassword: pwd);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) {
                  Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Delete failed: $e"), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text("Delete Permanently", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          "Profile",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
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
                          child: CircleAvatar(
                            radius: 40,
                            backgroundColor: primaryColor.withOpacity(0.1),
                            backgroundImage: _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                                ? MemoryImage(base64Decode(_profileImageUrl!))
                                : null,
                            child: _profileImageUrl == null || _profileImageUrl!.isEmpty
                                ? const Icon(Icons.person, size: 40, color: Color(0xFF00675B))
                                : null,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            _userName,
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        // Dropdown Menu with Password and Phone
                        _buildProfileMenu(),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // --- Animated Input Fields ---
                    _buildHoverField(_nameController, "User Name", Icons.person),
                    _buildHoverField(
                      _emailController,
                      "Email",
                      Icons.email,
                      keyboard: TextInputType.emailAddress,
                      enabled: false,
                    ),
                    _buildHoverField(
                      _passwordController,
                      "Password",
                      Icons.lock,
                      isPassword: true,
                      enabled: false,
                    ),
                    _buildHoverField(
                      _phoneController,
                      "Phone No",
                      Icons.phone,
                      keyboard: TextInputType.phone,
                    ),

                    const SizedBox(height: 40),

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
  Widget _buildHoverField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isPassword = false,
    TextInputType keyboard = TextInputType.text,
    bool enabled = true,
  }) {
    return _HoverWrapper(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: TextField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: keyboard,
          enabled: enabled,
          style: GoogleFonts.poppins(),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: GoogleFonts.poppins(),
            prefixIcon: Icon(icon, color: primaryColor),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor, width: 2),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }

  // --- Dropdown Menu (Arrow at Last) ---
  Widget _buildProfileMenu() {
    return PopupMenuButton<String>(
      icon: const Icon(
        Icons.keyboard_arrow_down,
        color: Colors.black87,
        size: 30,
      ),
      onSelected: (value) {
        if (value == 'logout') {
          _logout();
        }
      },
      itemBuilder: (BuildContext context) => [
        PopupMenuItem(
          enabled: false,
          child: Text(
            "Email: $_email",
            style: GoogleFonts.poppins(
              color: Colors.black,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        PopupMenuItem(
          enabled: false,
          child: Text(
            "Phone: $_phoneNumber",
            style: GoogleFonts.poppins(color: Colors.black),
          ),
        ),
        PopupMenuItem(
          enabled: false,
          child: Text(
            "Pass: $_password",
            style: GoogleFonts.poppins(color: Colors.black),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              const Icon(Icons.exit_to_app, color: Colors.red),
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
        transform: _isHovered
            ? (Matrix4.identity()..translate(0, -4, 0))
            : Matrix4.identity(),
        child: widget.child,
      ),
    );
  }
}

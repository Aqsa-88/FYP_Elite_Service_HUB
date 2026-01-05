import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // Add this to pubspec.yaml
import 'dart:io';
import 'custom_nav_bar.dart'; // Your custom nav bar import

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedIndex = 4;
  File? _profileImage; // Gallery image store karne ke liye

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

  final Color primaryColor = const Color(0xFF008080);

  @override
  void initState() {
    super.initState();
    _nameController.text = _userName;
    _emailController.text = _email;
    _passwordController.text = _password;
    _phoneController.text = _phoneNumber;
  }

  // --- Gallery Se Image Pick Karne Ka Function ---
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _profileImage = File(image.path);
      });
    }
  }

  void _saveProfile() {
    setState(() {
      _userName = _nameController.text;
      _email = _emailController.text;
      _password = _passwordController.text;
      _phoneNumber = _phoneController.text;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Profile Updated Successfully!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          "Profile",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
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
                      backgroundImage: _profileImage != null
                          ? FileImage(_profileImage!)
                          : const NetworkImage(
                                  "https://placehold.co/100x100/008080/ffffff?text=User",
                                )
                                as ImageProvider,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      _userName,
                      style: const TextStyle(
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
                "User@gmail.com",
                Icons.email,
                keyboard: TextInputType.emailAddress,
              ),
              _buildHoverField(
                _passwordController,
                "Password",
                Icons.lock,
                isPassword: true,
              ),
              _buildHoverField(
                _phoneController,
                "Phone No",
                Icons.phone,
                keyboard: TextInputType.phone,
              ),

              const SizedBox(height: 40),

              Center(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "Save Profile",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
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
  }) {
    return _HoverWrapper(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: TextField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: keyboard,
          decoration: InputDecoration(
            labelText: label,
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
          // Logout Logic
        }
      },
      itemBuilder: (BuildContext context) => [
        PopupMenuItem(
          enabled: false,
          child: Text(
            "Email: $_email",
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        PopupMenuItem(
          enabled: false,
          child: Text(
            "Phone: $_phoneNumber",
            style: const TextStyle(color: Colors.black),
          ),
        ),
        PopupMenuItem(
          enabled: false,
          child: Text(
            "Pass: $_password",
            style: const TextStyle(color: Colors.black),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.exit_to_app, color: Colors.red),
              SizedBox(width: 8),
              Text('Logout', style: TextStyle(color: Colors.red)),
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

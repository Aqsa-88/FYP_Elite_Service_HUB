// lib/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart'; // Import ImagePicker
import 'dart:io'; // Import dart:io for File

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _userNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneNoController = TextEditingController();

  bool _isUserInfoPopupVisible = false;
  String _displayedUserName = 'User Name'; // Default value

  File? _image; // Variable to store the selected image file

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  // Function to load data from SharedPreferences
  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userNameController.text = prefs.getString('userName') ?? 'User Name';
      _emailController.text = prefs.getString('email') ?? 'User@gmail.com';
      _passwordController.text = prefs.getString('password') ?? '********';
      _phoneNoController.text = prefs.getString('phoneNo') ?? '0300-1234567';

      _displayedUserName = _userNameController.text;

      // Load saved image path
      String? imagePath = prefs.getString('profileImagePath');
      if (imagePath != null) {
        final savedImageFile = File(imagePath);
        if (savedImageFile.existsSync()) {
          _image = savedImageFile;
        } else {
          _image = null; // Clear if path is invalid or file doesn't exist
          prefs.remove('profileImagePath'); // Clean up invalid path
        }
      }
    });
  }

  // Function to save data to SharedPreferences
  Future<void> _saveProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', _userNameController.text);
    await prefs.setString('email', _emailController.text);
    await prefs.setString('password', _passwordController.text);
    await prefs.setString('phoneNo', _phoneNoController.text);

    if (_image != null) {
      await prefs.setString('profileImagePath', _image!.path);
    } else {
      await prefs.remove('profileImagePath'); // Remove if no image is set
    }

    setState(() {
      _displayedUserName = _userNameController.text;
      // The popup content relies directly on controller texts, which are already updated.
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile Saved Successfully!')),
    );
  }

  // Function to pick an image from the gallery
  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
      // No need to call _saveProfileData here, as _saveProfileData will be called
      // when the "Save Profile" button is pressed, or you can call it here
      // if you want the image to persist immediately. For now, let's keep it
      // linked to the main save button for simplicity.
    }
  }

  @override
  void dispose() {
    _userNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneNoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Screen background color is white
      appBar: AppBar(
        backgroundColor: Colors.white, // Transparent AppBar
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // This GestureDetector allows tapping anywhere on the main content
          // to close the popup if it's visible.
          GestureDetector(
            onTap: () {
              if (_isUserInfoPopupVisible) {
                setState(() {
                  _isUserInfoPopupVisible = false;
                });
              }
            },
            // The rest of your existing SingleChildScrollView content
            child: SingleChildScrollView(
              physics: _isUserInfoPopupVisible
                  ? const NeverScrollableScrollPhysics()
                  : const AlwaysScrollableScrollPhysics(),
              // Prevent scroll when popup is open
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 50.0),
                    const Text(
                      'Profile',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 24.0),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _pickImage, // Call image picker on tap
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.grey[200],
                            // Placeholder background
                            backgroundImage: _image != null
                                ? FileImage(_image!) // Display selected image
                                : const AssetImage('assets/images/Avatar.png')
                                      as ImageProvider, // Default asset
                          ),
                        ),
                        const SizedBox(width: 40.0),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _isUserInfoPopupVisible =
                                          !_isUserInfoPopupVisible;
                                    });
                                  },
                                  child: const Icon(
                                    Icons.arrow_drop_down,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 4.0),
                                // Space between arrow and text
                                Text(
                                  _displayedUserName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 32.0),
                    _buildProfileInputField(
                      controller: _userNameController,
                      hintText: 'User Name',
                      onChanged: (text) {
                        setState(() {
                          _displayedUserName = text.isEmpty
                              ? 'User Name'
                              : text;
                        });
                      },
                    ),
                    const SizedBox(height: 20.0),
                    _buildProfileInputField(
                      controller: _emailController,
                      hintText: 'User@gmail.com',
                    ),
                    const SizedBox(height: 20.0),
                    _buildProfileInputField(
                      controller: _passwordController,
                      hintText: 'Password',
                      obscureText: true,
                    ),
                    const SizedBox(height: 20.0),
                    _buildProfileInputField(
                      controller: _phoneNoController,
                      hintText: 'Phone No',
                    ),
                    const SizedBox(height: 40.0),
                    Center(
                      child: ElevatedButton(
                        onPressed: _saveProfileData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF76CFD2),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 60,
                            vertical: 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child: const Text(
                          'Save Profile',
                          style: TextStyle(fontSize: 18, color: Colors.black),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30.0),
                  ],
                ),
              ),
            ),
          ),
          // User Info Popup
          if (_isUserInfoPopupVisible)
            Positioned(
              top: 140, // Adjust position to appear next to the username/arrow
              left: 90, // Adjusted left position to align with arrow
              child: Material(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  // Align popup content to left
                  children: [
                    CustomPaint(
                      painter: TrianglePainter(
                        strokeColor: Colors.black.withOpacity(0.7),
                        fillColor: const Color(0xFF76CFD2),
                        triangleDirection:
                            TriangleDirection.left, // Pointing left
                      ),
                      child: const SizedBox(width: 10, height: 10),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFF76CFD2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.black.withOpacity(0.7),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _displayedUserName, // Display displayed user name
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _emailController.text,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _phoneNoController.text,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileInputField({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, // Text box background color is white
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.black.withOpacity(0.2), // Border with 20% opacity
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 0, // Adjusted spread to avoid double border look
            blurRadius: 0, // Adjusted blur
            offset: const Offset(0, 0), // No offset for a cleaner border
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hintText,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
        ),
        style: const TextStyle(fontSize: 16, color: Colors.black),
      ),
    );
  }
}

enum TriangleDirection { left, right }

class TrianglePainter extends CustomPainter {
  final Color strokeColor;
  final PaintingStyle paintingStyle;
  final double strokeWidth;
  final Color fillColor;
  final TriangleDirection triangleDirection;

  TrianglePainter({
    this.strokeColor = Colors.black,
    this.paintingStyle = PaintingStyle.fill,
    this.strokeWidth = 1,
    required this.fillColor,
    this.triangleDirection = TriangleDirection.left,
  });

  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = fillColor
      ..style = paintingStyle
      ..strokeWidth = strokeWidth;

    Paint borderPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    Path path = Path();
    if (triangleDirection == TriangleDirection.right) {
      path.moveTo(0, size.height / 2);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height);
      path.close();
    } else {
      // Default to left for this implementation
      path.moveTo(size.width, size.height / 2);
      path.lineTo(0, 0);
      path.lineTo(0, size.height);
      path.close();
    }

    canvas.drawPath(path, paint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

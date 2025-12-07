// lib/screens/feedback_screen.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // For image picking

class FeedbackScreen extends StatefulWidget {
  final String transactionTitle; // To know which transaction feedback is for

  const FeedbackScreen({Key? key, required this.transactionTitle})
    : super(key: key);

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _rating = 0; // State for star rating
  final TextEditingController _commentController = TextEditingController();
  File? _imageFile; // To store the picked image

  final ImagePicker _picker = ImagePicker(); // Image picker instance

  // Function to pick image
  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Set AppBar background color to transparent and remove elevation
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      extendBodyBehindAppBar: true, // Body extends behind AppBar
      body: Padding(
        padding: const EdgeInsets.only(
          left: 16.0,
          top: 16.0,
          right: 16.0,
          bottom: 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 50.0),
            // Adjust space based on new title placement

            // "Feedback" title moved to body
            const Text(
              'Feedback',
              style: TextStyle(
                fontSize: 34, // As in your previous snippet
                fontWeight: FontWeight.bold,
                color: Colors.black, // Set text color to black
              ),
            ),
            const SizedBox(height: 16.0),

            // Space between Feedback title and next text
            Text(
              'How would you rate this Service? [${widget.transactionTitle}]',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16.0),
            // Star rating
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  icon: Icon(
                    index < _rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 40,
                  ),
                  onPressed: () {
                    setState(() {
                      _rating = index + 1;
                    });
                  },
                );
              }),
            ),
            const SizedBox(height: 20.0),
            const Text(
              'Any additional comments?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8.0),
            // Comment TextField
            TextField(
              controller: _commentController,
              maxLines: 5,
              style: const TextStyle(color: Colors.black),
              // <<< Set text color to black here
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                // <<< Background color is white
                hintText: 'Write a comment...',
                hintStyle: const TextStyle(color: Colors.grey),
                // Hint text is typically grey
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                  borderSide: const BorderSide(
                    color: Colors.grey,
                  ), // Grey border for consistency
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                  borderSide: const BorderSide(
                    color: Colors.grey,
                    width: 1.0,
                  ), // Grey border when enabled
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                  borderSide: const BorderSide(
                    color: Colors.blue,
                    width: 2.0,
                  ), // Blue border when focused
                ),
              ),
            ),
            const SizedBox(height: 14.0),
            // Add Picture section
            GestureDetector(
              onTap: _pickImage,
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.add_photo_alternate, size: 24),
                      const SizedBox(width: 8.0),
                      const Text('Add Picture'),
                      const Spacer(),
                      if (_imageFile != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: Image.file(
                            _imageFile!,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        // Placeholder image if no image selected
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: Image.asset(
                            'assets/images/booking1.png',
                            // Or any placeholder image
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
            // Pushes submit button to bottom
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Implement feedback submission logic
                  print('Rating: $_rating');
                  print('Comment: ${_commentController.text}');
                  print('Image selected: ${_imageFile?.path ?? "None"}');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Feedback Submitted!')),
                  );
                  Navigator.of(context).pop(); // Go back after submission
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF76CFD2), //
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15), //
                  ),
                ),
                child: const Text(
                  'Submit Feedback',
                  style: TextStyle(fontSize: 18, color: Colors.black), //
                ),
              ),
            ),
            const SizedBox(height: 20.0),
            Center(
              child: Container(width: 150, height: 5, color: Colors.black),
            ),
            const SizedBox(height: 8.0),
          ],
        ),
      ),
    );
  }
}

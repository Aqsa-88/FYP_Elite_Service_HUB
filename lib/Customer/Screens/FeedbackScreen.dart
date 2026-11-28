import 'dart:typed_data';
import 'dart:convert'; // Added for base64
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; 
import 'user_custom_nav_bar.dart'; 
import '../../widgets/animated_button.dart';
import '../../services/firestore_service.dart';
import '../../models/feedback.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackScreen extends StatefulWidget {
  final String transactionTitle;
  final String? bookingId;

  const FeedbackScreen({Key? key, required this.transactionTitle, this.bookingId})
      : super(key: key);

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _rating = 0;
  int _selectedIndex = 3;
  final TextEditingController _commentController = TextEditingController();
  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();
  bool _isSubmitting = false;
  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50, // Lower quality for base64 storage
      );
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        if (mounted) {
          setState(() {
            _imageBytes = bytes;
          });
        }
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  void _submitFeedback() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      String providerId = '';
      String serviceId = '';
      String? imageBase64;

      if (_imageBytes != null) {
        imageBase64 = base64Encode(_imageBytes!);
      }

      if (widget.bookingId != null && widget.bookingId!.trim().isNotEmpty) {
        final bookingDoc = await FirebaseFirestore.instance
            .collection('bookings')
            .doc(widget.bookingId)
            .get();
        
        if (bookingDoc.exists) {
          final data = bookingDoc.data()!;
          providerId = data['providerId'] ?? '';
          serviceId = data['serviceId'] ?? '';
        }
      }

      final feedback = FeedbackModel(
        id: '', // Auto-generated
        rating: _rating.toDouble(),
        comment: _commentController.text,
        createdAt: DateTime.now(),
        bookingId: widget.bookingId ?? '',
        providerId: providerId,
        serviceId: serviceId,
        imageUrl: null,
        imageBase64: imageBase64,
      );

      await _firestoreService.saveFeedback(feedback);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF328484),
            content: Text(
              providerId.isNotEmpty
                  ? 'Feedback Submitted! Provider notified.'
                  : 'Feedback Submitted! Thank you.',
            ),
          ),
        );
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          setState(() {
            _rating = 0;
            _commentController.clear();
            _imageBytes = null;
          });
          Navigator.pushReplacementNamed(context, '/Customerdashboard');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color tealGreen = Color(0xFF328484);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Feedback", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16.0),
            Text(
              widget.transactionTitle.trim().isNotEmpty
                  ? 'How would you rate this Service?\n[${widget.transactionTitle}]'
                  : 'How would you rate our Service?',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16.0),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  icon: Icon(
                    index < _rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 40,
                  ),
                  onPressed: () => setState(() => _rating = index + 1),
                );
              }),
            ),
            const SizedBox(height: 20.0),
            
            const Text(
              'Any additional comments?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12.0),
            
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[50],
                hintText: 'Write your experience...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15.0),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15.0),
                  borderSide: const BorderSide(color: tealGreen, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 20.0),

            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(15),
                splashColor: tealGreen.withOpacity(0.1),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.add_photo_alternate, size: 28, color: tealGreen),
                      const SizedBox(width: 12.0),
                      const Text(
                        'Add Picture',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                      const Spacer(),
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[200],
                          image: _imageBytes != null
                              ? DecorationImage(image: MemoryImage(_imageBytes!), fit: BoxFit.cover)
                              : null,
                        ),
                        child: _imageBytes == null 
                          ? const Icon(Icons.camera_alt, color: Colors.grey) 
                          : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 30.0),

            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: AnimatedButton(
                  onPressed: _isSubmitting ? () {} : _submitFeedback,
                  text: _isSubmitting ? 'Submitting...' : 'Submit Feedback',
                  color: tealGreen,
                ),
              ),
            ),
            const SizedBox(height: 20.0),
          ],
        ),
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}

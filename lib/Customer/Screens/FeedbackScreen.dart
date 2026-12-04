import 'dart:typed_data';
import 'dart:convert'; // Added for base64
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; 
import 'user_custom_nav_bar.dart'; 
import '../../theme/app_theme.dart';
import '../../widgets/animated_button.dart';
import '../../widgets/app_dialogs.dart';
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
  Map<String, dynamic>? _selectedBooking;
  Set<String> _reviewedBookingIds = const {};
  late final Stream<List<Map<String, dynamic>>> _bookingsStream =
      _firestoreService.getBookings();

  @override
  void initState() {
    super.initState();
    _loadReviewedBookingIds();
  }

  Future<void> _loadReviewedBookingIds() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('feedbacks')
          .limit(200)
          .get();
      if (!mounted) return;
      final ids = snap.docs
          .map((d) => d.data()['booking_id']?.toString().trim() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
      setState(() => _reviewedBookingIds = ids);
    } catch (_) {}
  }
  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 65, // Safe bounding for feedback photos
      );
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        if (bytes.length > 500 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Image is too large (max 500 KB). Please pick a smaller photo.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }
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
    if (_rating < 1 || _rating > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a star rating between 1 and 5.'), backgroundColor: Colors.orange),
      );
      return;
    }

    final commentText = _commentController.text.trim();
    if (commentText.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write a brief review (at least 4 characters).'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      String providerId = '';
      String serviceId = '';
      String effectiveBookingId = widget.bookingId?.trim() ?? '';
      String? imageBase64;

      if (_imageBytes != null) {
        imageBase64 = base64Encode(_imageBytes!);
      }

      if (effectiveBookingId.isEmpty && _selectedBooking != null) {
        effectiveBookingId = _selectedBooking!['id']?.toString() ?? '';
        providerId = _selectedBooking!['providerId']?.toString() ?? '';
        serviceId = _selectedBooking!['serviceId']?.toString() ?? '';
      } else if (effectiveBookingId.isNotEmpty) {
        final bookingDoc = await FirebaseFirestore.instance
            .collection('bookings')
            .doc(effectiveBookingId)
            .get();

        if (bookingDoc.exists) {
          final data = bookingDoc.data()!;
          final bStatus = (data['bookingStatus'] ?? '').toString().trim().toLowerCase();
          if (bStatus != 'completed') {
            throw Exception('Reviews can only be submitted after the booking is marked Completed.');
          }
          providerId = data['providerId'] ?? '';
          serviceId = data['serviceId'] ?? '';
        } else {
          throw Exception('Booking record not found.');
        }
      }

      if (effectiveBookingId.isEmpty) {
        throw Exception('Please select a Completed booking to submit a verified review.');
      }

      final feedback = FeedbackModel(
        id: '', // Auto-generated
        rating: _rating.toDouble(),
        comment: _commentController.text,
        createdAt: DateTime.now(),
        bookingId: effectiveBookingId,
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
    const Color tealGreen = AppColors.primary;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(
        context,
        title: "Feedback",
        showBack: Navigator.canPop(context),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16.0),
                if (widget.bookingId == null || widget.bookingId!.trim().isEmpty) ...[
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _bookingsStream,
                    builder: (context, snap) {
                      final seenIds = <String>{};
                      final bookings = (snap.data ?? []).where((b) {
                        final id = b['id']?.toString() ?? '';
                        if (id.isEmpty || !seenIds.add(id)) return false;
                        final st = (b['bookingStatus'] ?? '').toString().trim().toLowerCase();
                        final reviewed = b['hasFeedback'] == true ||
                            b['feedbackSubmitted'] == true ||
                            _reviewedBookingIds.contains(id);
                        return st == 'completed' && !reviewed;
                      }).toList();
                      if (bookings.isEmpty) {
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.mintSurfaceColor(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            'Completed services appear here for verified booking reviews.',
                            style: TextStyle(fontSize: 12.5, color: AppTheme.mutedTextColor(context)),
                          ),
                        );
                      }
                      final selectedId = _selectedBooking?['id']?.toString();
                      final safeValue = (selectedId != null &&
                              bookings.any((b) => b['id'].toString() == selectedId))
                          ? selectedId
                          : null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('fb_dd_${safeValue ?? 'none'}_${bookings.length}'),
                          initialValue: safeValue,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Select Completed Booking',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          items: bookings
                              .map((b) => DropdownMenuItem<String>(
                                    value: b['id'].toString(),
                                    child: Text(
                                      b['title']?.toString() ?? 'Booking',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _selectedBooking = bookings.firstWhere(
                                (b) => b['id'].toString() == val,
                                orElse: () => bookings.first,
                              );
                            });
                          },
                        ),
                      );
                    },
                  ),
                ],
                Text(
                  widget.transactionTitle.trim().isNotEmpty
                      ? 'How would you rate this Service?\n[${widget.transactionTitle}]'
                      : (_selectedBooking != null
                          ? 'How would you rate [${_selectedBooking!['title']}]?'
                          : 'How would you rate our Service?'),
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
                fillColor: AppTheme.canvasColor(context),
                hintText: 'Write your experience...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15.0),
                  borderSide: BorderSide(color: AppTheme.borderColor(context)),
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
            const SizedBox(height: 24.0),
            const Divider(),
            const SizedBox(height: 12.0),
            const Text(
              'My Submitted Feedbacks',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10.0),
            StreamBuilder<List<FeedbackModel>>(
              stream: _firestoreService.getCustomerFeedbacks(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final myFeedbacks = snap.data ?? [];
                if (myFeedbacks.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Text('No feedbacks submitted yet.', style: TextStyle(color: Colors.grey)),
                  );
                }
                return Column(
                  children: myFeedbacks.map((f) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        title: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 18),
                            const SizedBox(width: 4),
                            Text('${f.rating} / 5', style: const TextStyle(fontWeight: FontWeight.bold)),
                            const Spacer(),
                            Text(
                              f.status ?? 'Pending',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: (f.status ?? '').toLowerCase() == 'reviewed' ? Colors.green : Colors.orange,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit review',
                              icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF00675B)),
                              onPressed: () {
                                AppDialogs.showAnimated(
                                  context: context,
                                  builder: (_) => _EditFeedbackDialog(
                                    feedback: f,
                                    firestoreService: _firestoreService,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (f.comment.isNotEmpty) Text(f.comment),
                            if (f.providerReply != null && f.providerReply!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Provider Reply: ${f.providerReply}',
                                  style: const TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.w600),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 20.0),
          ],
        ),
      ),
      ),
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}

class _EditFeedbackDialog extends StatefulWidget {
  final FeedbackModel feedback;
  final FirestoreService firestoreService;

  const _EditFeedbackDialog({
    required this.feedback,
    required this.firestoreService,
  });

  @override
  State<_EditFeedbackDialog> createState() => _EditFeedbackDialogState();
}

class _EditFeedbackDialogState extends State<_EditFeedbackDialog> {
  late int _rating;
  late final TextEditingController _commentCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.feedback.rating.round().clamp(1, 5);
    _commentCtrl = TextEditingController(text: widget.feedback.comment);
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.firestoreService.updateMyFeedback(
        widget.feedback.id,
        rating: _rating.toDouble(),
        comment: _commentCtrl.text,
        serviceId: widget.feedback.serviceId,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review updated!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating review: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Edit Review', style: TextStyle(fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final star = i + 1;
              return IconButton(
                onPressed: _saving ? null : () => setState(() => _rating = star),
                icon: Icon(
                  star <= _rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 30,
                ),
              );
            }),
          ),
          TextField(
            controller: _commentCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Your review comment',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B)),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save', style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

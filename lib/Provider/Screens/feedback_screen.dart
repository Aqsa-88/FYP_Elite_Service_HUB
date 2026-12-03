import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/feedback.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/image_utils.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';
import 'custom_nav_bar.dart';
import 'package:intl/intl.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({Key? key}) : super(key: key);

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _selectedIndex = 3;
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  final Color underReviewColor = const Color(0xFF64B5F6);
  final Color cancelColor = const Color(0xFFE53935);
  final Color pendingColor = const Color(0xFF1E88E5);
  final Color tealGreenShadow = const Color(0xFF00675B);

  Widget _buildStatusBadge(String text) {
    Color color = pendingColor;
    if (text.toLowerCase().contains('review')) color = underReviewColor;
    if (text.toLowerCase().contains('cancel')) color = cancelColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildRatingStars(double rating) {
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;
    List<Widget> stars = [];
    for (int i = 0; i < 5; i++) {
      if (i < fullStars) {
        stars.add(const Icon(Icons.star, color: Colors.amber, size: 14));
      } else if (i == fullStars && hasHalfStar) {
        stars.add(const Icon(Icons.star_half, color: Colors.amber, size: 14));
      } else {
        stars.add(const Icon(Icons.star_border, color: Colors.grey, size: 14));
      }
    }
    return Row(children: stars);
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
        style: TextStyle(color: AppTheme.textColor(context)),
        decoration: InputDecoration(
          hintText: "Search Feedback",
          prefixIcon: const Icon(Icons.menu, color: Colors.grey),
          suffixIcon: const Icon(Icons.search, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: AppTheme.canvasColor(context),
          contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvasColor(context),
      appBar: AppTheme.buildAppBar(context, title: "Customer Feedback", showBack: false),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: StreamBuilder<List<FeedbackModel>>(
                  stream: _firestoreService.getFeedbacks(providerId: currentUserId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      debugPrint("Feedback Stream Error: ${snapshot.error}");
                      return Center(child: Text("Error: ${snapshot.error}"));
                    }

                    final allFeedbacks = snapshot.data ?? [];
                    final feedbacks = _searchQuery.isEmpty
                        ? allFeedbacks
                        : allFeedbacks
                            .where((f) => f.comment.toLowerCase().contains(_searchQuery))
                            .toList();

                    if (feedbacks.isEmpty) {
                      return const Center(child: Text("No feedback received yet."));
                    }

                    return ListView.builder(
                      itemCount: feedbacks.length,
                      itemBuilder: (context, index) {
                        final fb = feedbacks[index];
                        return _FeedbackHoverCard(
                          key: ValueKey(fb.id),
                          feedback: fb,
                          tealShadow: tealGreenShadow,
                          ratingStars: _buildRatingStars(fb.rating),
                          statusBadge: _buildStatusBadge(fb.status ?? 'Pending'),
                          onReply: () => _showReplyDialog(fb),
                        );
                      },
                    );
                  }
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }

  void _showReplyDialog(FeedbackModel fb) {
    AppDialogs.showAnimated(
      context: context,
      builder: (_) => _ReplyFeedbackDialog(
        feedback: fb,
        firestoreService: _firestoreService,
        accentColor: tealGreenShadow,
      ),
    );
  }
}

class _ReplyFeedbackDialog extends StatefulWidget {
  final FeedbackModel feedback;
  final FirestoreService firestoreService;
  final Color accentColor;

  const _ReplyFeedbackDialog({
    required this.feedback,
    required this.firestoreService,
    required this.accentColor,
  });

  @override
  State<_ReplyFeedbackDialog> createState() => _ReplyFeedbackDialogState();
}

class _ReplyFeedbackDialogState extends State<_ReplyFeedbackDialog> {
  late final TextEditingController _replyCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _replyCtrl = TextEditingController(text: widget.feedback.providerReply ?? '');
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveReply() async {
    setState(() => _saving = true);
    try {
      await widget.firestoreService.updateFeedbackStatus(
        widget.feedback.id,
        status: 'Reviewed',
        reply: _replyCtrl.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save reply: $e')),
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
      title: const Text("Reply to Feedback"),
      content: TextField(
        controller: _replyCtrl,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: "Write your response...",
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: widget.accentColor),
          onPressed: _saving ? null : _saveReply,
          child: Text(_saving ? "Saving..." : "Save Reply", style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

class _FeedbackHoverCard extends StatefulWidget {
  final FeedbackModel feedback;
  final Color tealShadow;
  final Widget ratingStars;
  final Widget statusBadge;
  final VoidCallback onReply;

  const _FeedbackHoverCard({
    super.key,
    required this.feedback,
    required this.tealShadow,
    required this.ratingStars,
    required this.statusBadge,
    required this.onReply,
  });

  @override
  State<_FeedbackHoverCard> createState() => _FeedbackHoverCardState();
}

class _FeedbackHoverCardState extends State<_FeedbackHoverCard> {
  bool _isHovered = false;
  String _customerName = 'Loading...';
  String _serviceTitle = 'Loading...';

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  void _fetchDetails() async {
    final FirestoreService firestoreService = FirestoreService();
    String customerName = 'Customer';
    String serviceTitle = 'Service';

    try {
      if (widget.feedback.bookingId.trim().isNotEmpty) {
        final bookingDoc = await FirebaseFirestore.instance
            .collection('bookings')
            .doc(widget.feedback.bookingId)
            .get();
        if (bookingDoc.exists) {
          final data = bookingDoc.data();
          serviceTitle = data?['title']?.toString() ?? 'Service';
          final userId = data?['userId']?.toString() ?? '';
          if (userId.isNotEmpty) {
            final userData = await firestoreService.getUserData(userId);
            customerName = userData?['name']?.toString() ?? 'Customer';
          }
        }
      } else if (widget.feedback.serviceId.trim().isNotEmpty) {
        final serviceDoc = await FirebaseFirestore.instance
            .collection('Services')
            .doc(widget.feedback.serviceId)
            .get();
        if (serviceDoc.exists) {
          serviceTitle = serviceDoc.data()?['title']?.toString() ?? 'Service';
        }
      }
    } catch (_) {
      // Booking or user document may have been deleted; keep graceful fallbacks.
    }

    if (mounted) {
      setState(() {
        _customerName = customerName;
        _serviceTitle = serviceTitle;
      });
    }
  }

  Widget _buildDetailRow(String label, Widget valueWidget) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: AppTheme.textColor(context),
              ),
            ),
          ),
          const Text(": ", style: TextStyle(fontWeight: FontWeight.w500)),
          Expanded(child: valueWidget),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = widget.feedback.createdAt != null 
        ? DateFormat('dd MMMM yyyy').format(widget.feedback.createdAt!)
        : 'Unknown Date';

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 12),
        transform: _isHovered
            ? (Matrix4.identity()..translate(0, -5, 0))
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? widget.tealShadow.withOpacity(0.3)
                  : Colors.black.withOpacity(0.05),
              blurRadius: _isHovered ? 10 : 4,
              offset: _isHovered ? const Offset(0, 5) : const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Feedback Summary",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Divider(height: 15, thickness: 0.8),
              _buildDetailRow(
                "Customer Name",
                Text(_customerName, style: const TextStyle(fontSize: 13)),
              ),
              _buildDetailRow(
                "Services",
                Text(_serviceTitle, style: const TextStyle(fontSize: 13)),
              ),
              _buildDetailRow(
                "Date",
                Text(dateStr, style: const TextStyle(fontSize: 13)),
              ),
              _buildDetailRow("Rating", widget.ratingStars),
              
              if (widget.feedback.imageBase64 != null || widget.feedback.imageUrl != null)
                _buildDetailRow(
                  "Picture",
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6.0),
                    child: ImageUtils.buildImage(
                      (widget.feedback.imageBase64 != null && widget.feedback.imageBase64!.isNotEmpty)
                          ? widget.feedback.imageBase64
                          : widget.feedback.imageUrl,
                      height: 45,
                      width: 65,
                      fallback: Container(
                        height: 45,
                        width: 65,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.broken_image, size: 20, color: Colors.grey),
                      ),
                    ),
                  ),
                ),

              _buildDetailRow(
                "Comment",
                Text(
                  widget.feedback.comment,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              _buildDetailRow("Status", widget.statusBadge),
              if (widget.feedback.providerReply != null && widget.feedback.providerReply!.isNotEmpty)
                _buildDetailRow(
                  "Your Reply",
                  Text(widget.feedback.providerReply!, style: const TextStyle(fontSize: 13, color: Color(0xFF00675B))),
                ),
              if (widget.feedback.id.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: widget.onReply,
                    icon: const Icon(Icons.reply, size: 16),
                    label: Text(widget.feedback.providerReply?.isNotEmpty == true ? "Edit Reply" : "Reply & Mark Reviewed"),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

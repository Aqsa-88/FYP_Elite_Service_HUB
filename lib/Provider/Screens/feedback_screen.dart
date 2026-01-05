import 'package:flutter/material.dart';
import 'custom_nav_bar.dart';

// --- Feedback Data Model ---
enum FeedbackStatus { underReview, cancel, pending }

class FeedbackDetail {
  final String customerName;
  final String serviceName;
  final String complainDate;
  final double rating;
  final String imageUrl;
  final String comment;
  final FeedbackStatus status;

  const FeedbackDetail({
    required this.customerName,
    required this.serviceName,
    required this.complainDate,
    required this.rating,
    required this.imageUrl,
    required this.comment,
    required this.status,
  });
}

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({Key? key}) : super(key: key);

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _selectedIndex = 3;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  final Color underReviewColor = const Color(0xFF64B5F6);
  final Color cancelColor = const Color(0xFFE53935);
  final Color pendingColor = const Color(0xFF1E88E5);
  final Color tealGreenShadow = const Color(0xFF008080);

  final List<FeedbackDetail> feedbacks = const [
    FeedbackDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      complainDate: "Date 20 June 2025",
      rating: 4.5,
      imageUrl:
          "https://images.unsplash.com/photo-1516035069371-29a1b244cc32?q=80&w=500",
      comment: "That provider not response well. They are Rude",
      status: FeedbackStatus.underReview,
    ),
    FeedbackDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      complainDate: "Date 20 June 2025",
      rating: 4.5,
      imageUrl:
          "https://images.unsplash.com/photo-1516035069371-29a1b244cc32?q=80&w=500",
      comment: "That provider not response well. They are Rude",
      status: FeedbackStatus.cancel,
    ),
    FeedbackDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      complainDate: "Date 20 June 2025",
      rating: 4.5,
      imageUrl:
          "https://images.unsplash.com/photo-1516035069371-29a1b244cc32?q=80&w=500",
      comment: "That provider not response well. They are Rude",
      status: FeedbackStatus.pending,
    ),
  ];

  Color _getFeedbackStatusColor(FeedbackStatus status) {
    switch (status) {
      case FeedbackStatus.underReview:
        return underReviewColor;
      case FeedbackStatus.cancel:
        return cancelColor;
      case FeedbackStatus.pending:
        return pendingColor;
    }
  }

  // --- Chota Badge Widget ---
  Widget _buildStatusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 3,
      ), // Choti padding
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 11, // Chota font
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
        color: Colors.white,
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
        decoration: InputDecoration(
          hintText: "Search Booking",
          prefixIcon: const Icon(Icons.menu, color: Colors.grey),
          suffixIcon: const Icon(Icons.search, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 15,
            horizontal: 10,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          "FeedBack",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: ListView.builder(
                  itemCount: feedbacks.length,
                  itemBuilder: (context, index) {
                    return _FeedbackHoverCard(
                      detail: feedbacks[index],
                      statusColor: _getFeedbackStatusColor(
                        feedbacks[index].status,
                      ),
                      tealShadow: tealGreenShadow,
                      ratingStars: _buildRatingStars(feedbacks[index].rating),
                      statusBadge: _buildStatusBadge(
                        feedbacks[index].status.toString().split('.').last,
                        _getFeedbackStatusColor(feedbacks[index].status),
                      ),
                    );
                  },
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
}

class _FeedbackHoverCard extends StatefulWidget {
  final FeedbackDetail detail;
  final Color statusColor;
  final Color tealShadow;
  final Widget ratingStars;
  final Widget statusBadge;

  const _FeedbackHoverCard({
    required this.detail,
    required this.statusColor,
    required this.tealShadow,
    required this.ratingStars,
    required this.statusBadge,
  });

  @override
  State<_FeedbackHoverCard> createState() => _FeedbackHoverCardState();
}

class _HoverWrapperState {} // Not needed, logic in card

class _FeedbackHoverCardState extends State<_FeedbackHoverCard> {
  bool _isHovered = false;

  Widget _buildDetailRow(String label, Widget valueWidget) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110, // Adjusted for smaller UI
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: Colors.black87,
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
          color: Colors.white,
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
                Text(
                  widget.detail.customerName,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              _buildDetailRow(
                "Services",
                Text(
                  widget.detail.serviceName,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              _buildDetailRow(
                "Complain Date",
                Text(
                  widget.detail.complainDate,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              _buildDetailRow("Rating", widget.ratingStars),
              _buildDetailRow(
                "Picture",
                ClipRRect(
                  borderRadius: BorderRadius.circular(6.0),
                  child: Image.network(
                    widget.detail.imageUrl,
                    height: 45, // Choti image height
                    width: 65, // Choti image width
                    fit: BoxFit.cover,
                    // SLOW RELOAD ANIMATION
                    frameBuilder:
                        (context, child, frame, wasSynchronouslyLoaded) {
                          if (wasSynchronouslyLoaded) return child;
                          return AnimatedOpacity(
                            opacity: frame == null ? 0 : 1,
                            duration: const Duration(
                              seconds: 1,
                            ), // 1 sec slow fade
                            curve: Curves.easeOut,
                            child: child,
                          );
                        },
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 45,
                      width: 65,
                      color: Colors.grey.shade200,
                      child: const Icon(
                        Icons.broken_image,
                        size: 20,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),
              _buildDetailRow(
                "Comment",
                Text(
                  widget.detail.comment,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              _buildDetailRow("Status", widget.statusBadge),
            ],
          ),
        ),
      ),
    );
  }
}

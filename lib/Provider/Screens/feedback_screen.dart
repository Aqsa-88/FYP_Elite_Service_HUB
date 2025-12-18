import 'package:flutter/material.dart';
// Import your Custom Navigation Bar widget
// NOTE: Adjust the path as necessary for your project structure
import 'custom_nav_bar.dart';

// --- Feedback Data Model ---
enum FeedbackStatus {
  underReview,
  cancel,
  pending,
}

class FeedbackDetail {
  final String customerName;
  final String serviceName;
  final String complainDate;
  final double rating; // Using double for 5.0 rating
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

// 💥 CHANGED to StatefulWidget 💥
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({Key? key}) : super(key: key);

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  // 1. Navigation State Setup (Feedback/Favorites is typically index 3)
  int _selectedIndex = 3;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    // Navigation (pushReplacementNamed) is handled inside CustomNavBar
  }

  // --- Theme Colors ---
  final Color underReviewColor = const Color(0xFF64B5F6); // Light Blue
  final Color cancelColor = const Color(0xFFE53935); // Red
  final Color pendingColor = const Color(0xFF1E88E5); // Darker Blue/Pending

  // --- Dummy Data ---
  final List<FeedbackDetail> feedbacks = const [
    FeedbackDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      complainDate: "Date 20 June 2025",
      rating: 4.5,
      imageUrl: "https://placehold.co/600x400/008080/ffffff?text=Service+Pic+1",
      comment: "That provider not response well. They are Rude",
      status: FeedbackStatus.underReview,
    ),
    FeedbackDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      complainDate: "Date 20 June 2025",
      rating: 4.5,
      imageUrl: "https://placehold.co/600x400/008080/ffffff?text=Service+Pic+2",
      comment: "That provider not response well. They are Rude",
      status: FeedbackStatus.cancel,
    ),
    FeedbackDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      complainDate: "Date 20 June 2025",
      rating: 4.5,
      imageUrl: "https://placehold.co/600x400/008080/ffffff?text=Service+Pic+3",
      comment: "That provider not response well. They are Rude",
      status: FeedbackStatus.pending,
    ),
  ];

  // --- Helper to get color based on Feedback Status ---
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

  // --- Widget for Status Badges ---
  Widget _buildStatusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  // --- Widget for Star Rating ---
  Widget _buildRatingStars(double rating) {
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;
    List<Widget> stars = [];

    for (int i = 0; i < 5; i++) {
      if (i < fullStars) {
        stars.add(const Icon(Icons.star, color: Colors.amber, size: 16));
      } else if (i == fullStars && hasHalfStar) {
        stars.add(const Icon(Icons.star_half, color: Colors.amber, size: 16));
      } else {
        stars.add(const Icon(Icons.star_border, color: Colors.grey, size: 16));
      }
    }
    return Row(children: stars);
  }

  // --- Widget for a single feedback card ---
  Widget _buildFeedbackCard(FeedbackDetail detail) {
    final statusColor = _getFeedbackStatusColor(detail.status);

    // Helper function for consistent detail rows
    Widget _buildDetailRow(String label, Widget valueWidget) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120, // Aligning labels
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
            ),
            const Text(
              ": ",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            Expanded(
              child: valueWidget,
            ),
          ],
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Feedback Summary",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Divider(height: 20, thickness: 1),

            _buildDetailRow(
              "Customer Name",
              Text(detail.customerName, style: const TextStyle(fontSize: 15)),
            ),
            _buildDetailRow(
              "Services",
              Text(detail.serviceName, style: const TextStyle(fontSize: 15)),
            ),
            _buildDetailRow(
              "Complain Date",
              Text(detail.complainDate, style: const TextStyle(fontSize: 15)),
            ),
            _buildDetailRow(
              "Rating",
              _buildRatingStars(detail.rating),
            ),
            _buildDetailRow(
              "Picture",
              ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
                child: Image.network(
                  detail.imageUrl,
                  height: 60,
                  width: 80,
                  fit: BoxFit.cover,
                  // Placeholder for when image fails or loads
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 60,
                    width: 80,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ),
            _buildDetailRow(
              "Comment",
              Text(detail.comment, style: const TextStyle(fontSize: 15)),
            ),
            const SizedBox(height: 10),
            _buildDetailRow(
              "Status",
              _buildStatusBadge(
                detail.status.toString().split('.').last,
                statusColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Search Bar Widget ---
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
          contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "FeedBack",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28, // Large title font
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
                    return _buildFeedbackCard(feedbacks[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      // 💥 Custom Bottom Navigation Bar Added Here 💥
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}
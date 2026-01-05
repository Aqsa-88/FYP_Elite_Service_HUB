import 'package:flutter/material.dart';
import 'custom_nav_bar.dart';

// --- Notification Data Model (Remains Same) ---
enum NotificationType { booking, review, complaint }

class AppNotification {
  final String title;
  final String message;
  final NotificationType type;
  final IconData icon;
  final Color color;

  const AppNotification({
    required this.title,
    required this.message,
    required this.type,
    required this.icon,
    required this.color,
  });
}

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  int _selectedIndex = 2;

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  final Color bookingColor = const Color(0xFF00C853);
  final Color reviewColor = const Color(0xFFFB8C00);
  final Color complaintColor = const Color(0xFFE53935);
  final Color tealGreenShadow = const Color(
    0xFF008080,
  ); // Professional Teal Green Shadow

  final List<AppNotification> notifications = const [
    AppNotification(
      title: "New Booking Today!",
      message:
          "You have received a new booking from Zain Malik. \nBooking ID: AAQS/1234\nService: Car Rental - Civic 2020\nEarnings: PKR 4800 (after 20% admin commission)\nCheck details in your dashboard.",
      type: NotificationType.booking,
      icon: Icons.check_circle,
      color: Color(0xFFE0F2F1),
    ),
    AppNotification(
      title: "New Review Received ✨",
      message:
          "Message: You've received a 5⭐ review from Zain Malik on your service 'Civic 2020 Rental'. \n\"Great service, car was clean!\"\nView it in your Ratings section.",
      type: NotificationType.review,
      icon: Icons.star,
      color: Color(0xFFFFF3E0),
    ),
    AppNotification(
      title: "New Complained Filed",
      message:
          "Complaint received from Zain Malik regarding \"Civic 2020 Rental\".\nReason: Late arrival\nCheck Complaints section to take action.",
      type: NotificationType.complaint,
      icon: Icons.warning,
      color: Color(0xFFFBEFEF),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          "Notification",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    // 💥 Wrapped with the Hover Class 💥
                    return _NotificationHoverCard(
                      notification: notifications[index],
                      bookingColor: bookingColor,
                      reviewColor: reviewColor,
                      complaintColor: complaintColor,
                      tealShadow: tealGreenShadow,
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
}

// 💥 NEW: Hoverable Notification Card Class 💥
class _NotificationHoverCard extends StatefulWidget {
  final AppNotification notification;
  final Color bookingColor;
  final Color reviewColor;
  final Color complaintColor;
  final Color tealShadow;

  const _NotificationHoverCard({
    required this.notification,
    required this.bookingColor,
    required this.reviewColor,
    required this.complaintColor,
    required this.tealShadow,
  });

  @override
  State<_NotificationHoverCard> createState() => _NotificationHoverCardState();
}

class _NotificationHoverCardState extends State<_NotificationHoverCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color iconColor;
    Color titleColor;

    switch (widget.notification.type) {
      case NotificationType.booking:
        iconColor = widget.bookingColor;
        titleColor = widget.bookingColor;
        break;
      case NotificationType.review:
        iconColor = widget.reviewColor;
        titleColor = widget.reviewColor;
        break;
      case NotificationType.complaint:
        iconColor = widget.complaintColor;
        titleColor = widget.complaintColor;
        break;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 15),
        // Hover Lift Effect (Move up by 6 pixels)
        transform: _isHovered
            ? (Matrix4.identity()..translate(0, -6, 0))
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: widget.notification.color,
          borderRadius: BorderRadius.circular(15),
          //border: Border.none, // Explicitly No border
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? widget.tealShadow.withOpacity(
                      0.4,
                    ) // Teal Green Shadow on hover
                  : Colors.black.withOpacity(0.05), // Normal subtle shadow
              blurRadius: _isHovered ? 12 : 4,
              offset: _isHovered ? const Offset(0, 6) : const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(widget.notification.icon, color: iconColor, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.notification.title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20, thickness: 0.5),
              Text(
                widget.notification.message,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

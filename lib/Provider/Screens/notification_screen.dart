import 'package:flutter/material.dart';
// Import your Custom Navigation Bar widget
// NOTE: Adjust the path as necessary for your project structure
import 'custom_nav_bar.dart';

// --- Notification Data Model ---
enum NotificationType {
  booking,
  review,
  complaint,
}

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

// 💥 CHANGED to StatefulWidget 💥
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  // 1. Navigation State Setup (Notification is typically index 2)
  int _selectedIndex = 2;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    // Navigation (pushReplacementNamed) is handled inside CustomNavBar
  }

  // --- Theme Colors ---
  final Color bookingColor = const Color(0xFF00C853); // Green for Booking/Success
  final Color reviewColor = const Color(0xFFFB8C00); // Orange for Review/Warning
  final Color complaintColor = const Color(0xFFE53935); // Red for Complaint/Error

  // --- Dummy Data ---
  final List<AppNotification> notifications = const [
    AppNotification(
      title: "New Booking Today!",
      message:
      "You have received a new booking from Zain Malik. \nBooking ID: AAQS/1234\nService: Car Rental - Civic 2020\nEarnings: PKR 4800 (after 20% admin commission)\nCheck details in your dashboard.",
      type: NotificationType.booking,
      icon: Icons.check_circle,
      color: Color(0xFFE0F2F1), // Light Teal background
    ),
    AppNotification(
      title: "New Review Received ✨",
      message:
      "Message: You've received a 5⭐ review from Zain Malik on your service 'Civic 2020 Rental'. \n\"Great service, car was clean!\"\nView it in your Ratings section.",
      type: NotificationType.review,
      icon: Icons.star,
      color: Color(0xFFFFF3E0), // Light Orange background
    ),
    AppNotification(
      title: "New Complained Filed",
      message:
      "Complaint received from Zain Malik regarding \"Civic 2020 Rental\".\nReason: Late arrival\nCheck Complaints section to take action.",
      type: NotificationType.complaint,
      icon: Icons.warning,
      color: Color(0xFFFBEFEF), // Light Red background
    ),
  ];

  // --- Widget for a single notification card ---
  Widget _buildNotificationCard(AppNotification notification) {
    Color iconColor;
    Color titleColor;

    switch (notification.type) {
      case NotificationType.booking:
        iconColor = bookingColor;
        titleColor = bookingColor;
        break;
      case NotificationType.review:
        iconColor = reviewColor;
        titleColor = reviewColor;
        break;
      case NotificationType.complaint:
        iconColor = complaintColor;
        titleColor = complaintColor;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Container(
        decoration: BoxDecoration(
          color: notification.color, // Type-specific background color
          borderRadius: BorderRadius.circular(15),
        ),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Row
            Row(
              children: [
                Icon(notification.icon, color: iconColor, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    notification.title,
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

            // Message Body
            Text(
              notification.message,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 5),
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
          "Notification",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28, // Slightly larger title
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
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    return _buildNotificationCard(notifications[index]);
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
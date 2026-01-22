import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';

class CustomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;

  const CustomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  // روٹس کی ترتیب: [Home, Inbox, Alerts, Favorites, Profile]
  final List<String> _routes = const [
    '/Customerdashboard', // 0
    '/MessageListScreen', // 1
    '/NotificationScreen', // 2
    '/Feedback', // 3
    '/ProfileScreen', // 4
  ];

  void _navigateToRoute(BuildContext context, int index) {
    onItemTapped(index);
    // PushReplacementNamed استعمال کریں تاکہ Navigation Stack صاف رہے۔
    Navigator.pushReplacementNamed(context, _routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // 💥 یہاں تبدیلی کی گئی ہے 💥
      decoration: BoxDecoration(
        color: Colors.white,
        // ✅ بارڈر ریڈیئس (Corner Radius) شامل کیا گیا
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            spreadRadius: 0,
            blurRadius: 10,
            offset: const Offset(0, -3), // Shadow اوپر کی طرف
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          items: <BottomNavigationBarItem>[
            // Home (Index 0)
            BottomNavigationBarItem(
              icon: Icon(selectedIndex == 0 ? Icons.home : Icons.home_outlined),
              label: 'Home',
            ),
            // Inbox/Message (Index 1)
            BottomNavigationBarItem(
              icon: StreamBuilder<int>(
                stream: FirestoreService().getTotalUnreadMessagesCount(),
                builder: (context, snapshot) {
                  int totalUnread = snapshot.data ?? 0;
                  return _buildBadgeIcon(
                    selectedIndex == 1 ? Icons.email : Icons.mail_outline,
                    totalUnread,
                    Colors.redAccent,
                  );
                },
              ),
              label: 'Inbox',
            ),
            // Notifications/Alerts (Index 2)
            BottomNavigationBarItem(
              icon: StreamBuilder<QuerySnapshot>(
                stream: FirestoreService().getNotifications(),
                builder: (context, snapshot) {
                  int unreadNotifications = 0;
                  if (snapshot.hasData) {
                    unreadNotifications = snapshot.data!.docs
                        .where((doc) => (doc.data() as Map<String, dynamic>)['isRead'] == false)
                        .length;
                  }
                  return _buildBadgeIcon(
                    selectedIndex == 2 ? Icons.notifications : Icons.notifications_none,
                    unreadNotifications,
                    Colors.orange.shade700,
                  );
                },
              ),
              label: 'Alerts',
            ),
            // Favorites/Feedback (Index 3)
            BottomNavigationBarItem(
              icon: Icon(selectedIndex == 3 ? Icons.favorite : Icons.favorite_border),
              label: 'Favorites',
            ),
            // Profile Picture (Index 4)
            BottomNavigationBarItem(
              icon: Container(
                padding: selectedIndex == 4 ? const EdgeInsets.all(1) : EdgeInsets.zero,
                decoration: BoxDecoration(
                  border: selectedIndex == 4
                      ? Border.all(color: const Color(0xFF00675B), width: 2)
                      : null,
                  shape: BoxShape.circle,
                ),
                child: const CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.grey,
                  child: Icon(Icons.person, color: Colors.white, size: 16),
                ),
              ),
              label: 'Profile',
            ),
          ],
          currentIndex: selectedIndex,
          selectedItemColor: const Color(0xFF00675B),
          unselectedItemColor: Colors.grey.shade600,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            _navigateToRoute(context, index);
          },
        ),
      ),
    );
  }

  Widget _buildBadgeIcon(IconData icon, int count, Color badgeColor) {
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Icon(icon, size: 28),
          ),
          if (count > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, spreadRadius: 1)
                  ],
                ),
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                child: Text(
                  '$count',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.visible,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';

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
              icon: Icon(selectedIndex == 1 ? Icons.email : Icons.mail_outline),
              label: 'Inbox',
            ),
            // Notifications/Alerts (Index 2)
            BottomNavigationBarItem(
              icon: Icon(selectedIndex == 2 ? Icons.notifications : Icons.notifications_none),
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
}
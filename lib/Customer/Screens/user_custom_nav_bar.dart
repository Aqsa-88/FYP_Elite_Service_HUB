import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../../services/firestore_service.dart';
import '../../models/chat.dart';

class CustomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;

  const CustomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  // روٹس کی ترتیب: [Customerdashboard, Inbox, Alerts, Favorites, Profile]
  final List<String> _routes = const [
    '/Customerdashboard', // 0
    '/MessageListScreen', // 1
    '/NotificationScreen', // 2
    '/Feedback', // 3
    '/ProfileScreen', // 4
  ];

  void _navigateToRoute(BuildContext context, int index) {
    onItemTapped(index);
    Navigator.pushReplacementNamed(context, _routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1B5E57), // The teal green background
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            spreadRadius: 0,
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        child: BottomNavigationBar(
          items: <BottomNavigationBarItem>[
            // Home (Index 0)
            BottomNavigationBarItem(
              icon: Icon(selectedIndex == 0 ? Icons.home : Icons.home_outlined),
              label: 'Home',
            ),
            // Inbox/Message (Index 1)
            BottomNavigationBarItem(
              icon: StreamBuilder<int>(
                stream: firestoreService.getTotalUnreadMessagesCount(),
                builder: (context, snapshot) {
                  int totalUnread = snapshot.data ?? 0;
                  return SizedBox(
                    width: 36,
                    height: 36,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Icon(selectedIndex == 1 ? Icons.email : Icons.mail_outline, size: 28),
                        ),
                        if (totalUnread > 0)
                          Positioned(
                            right: -4,
                            top: -4,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade700,
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFF1B5E57), width: 1.5),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, spreadRadius: 1)
                                ],
                              ),
                              constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                              child: Text(
                                '$totalUnread',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.visible,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              label: 'Inbox',
            ),
            // Notifications/Alerts (Index 2)
            BottomNavigationBarItem(
              icon: StreamBuilder<QuerySnapshot>(
                stream: firestoreService.getNotifications(),
                builder: (context, snapshot) {
                  int unreadNotifications = 0;
                  if (snapshot.hasData) {
                    unreadNotifications = snapshot.data!.docs
                        .where((doc) => (doc.data() as Map<String, dynamic>)['isRead'] == false)
                        .length;
                  }
                  return SizedBox(
                    width: 36,
                    height: 36,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Icon(selectedIndex == 2 ? Icons.notifications : Icons.notifications_none, size: 28),
                        ),
                        if (unreadNotifications > 0)
                          Positioned(
                            right: -4,
                            top: -4,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade700, 
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFF1B5E57), width: 1.5),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, spreadRadius: 1)
                                ],
                              ),
                              constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                              child: Text(
                                '$unreadNotifications',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              label: 'Alerts',
            ),
            // Favorites/Feedback (Index 3)
            BottomNavigationBarItem(
              icon: Icon(selectedIndex == 3 ? Icons.favorite : Icons.favorite_border),
              label: 'Feedback',
            ),
            // Profile Picture (Index 4)
            BottomNavigationBarItem(
              icon: StreamBuilder<DocumentSnapshot>(
                stream: firestoreService.getUserStream(),
                builder: (context, snapshot) {
                  String? profileImage;
                  if (snapshot.hasData && snapshot.data!.exists) {
                     final data = snapshot.data!.data() as Map<String, dynamic>?;
                     profileImage = data?['profileImage'];
                  }

                  return Container(
                    padding: selectedIndex == 4 ? const EdgeInsets.all(2) : EdgeInsets.zero,
                    decoration: BoxDecoration(
                      border: selectedIndex == 4
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      backgroundImage: profileImage != null && profileImage.isNotEmpty
                          ? MemoryImage(base64Decode(profileImage))
                          : null,
                      child: profileImage == null || profileImage.isEmpty
                          ? const Icon(Icons.person, color: Colors.white, size: 16)
                          : null,
                    ),
                  );
                }
              ),
              label: 'Profile',
            ),
          ],
          currentIndex: selectedIndex,
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white.withOpacity(0.6),
          showSelectedLabels: false,
          showUnselectedLabels: false,
          backgroundColor: const Color(0xFF1B5E57),
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            _navigateToRoute(context, index);
          },
        ),
      ),
    );
  }
}
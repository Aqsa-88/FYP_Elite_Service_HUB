import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_strings.dart';
import '../../utils/image_utils.dart';

class CustomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;

  const CustomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  // Routes order: [Customerdashboard, Inbox, Alerts, Favorites, Profile]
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

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            height: 52,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1B5E57),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.14),
                  spreadRadius: 0,
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BottomNavigationBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                iconSize: 21,
                selectedFontSize: 0,
                unselectedFontSize: 0,
                items: <BottomNavigationBarItem>[
                  BottomNavigationBarItem(
                    icon: Icon(selectedIndex == 0 ? Icons.home : Icons.home_outlined),
                    label: context.tx('Home'),
                  ),
                  BottomNavigationBarItem(
                    icon: StreamBuilder<int>(
                      stream: firestoreService.getTotalUnreadMessagesCount(),
                      builder: (context, snapshot) {
                        int totalUnread = snapshot.data ?? 0;
                        return _buildBadgeIcon(
                          selectedIndex == 1 ? Icons.email : Icons.mail_outline,
                          totalUnread,
                        );
                      },
                    ),
                    label: context.tx('Inbox'),
                  ),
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
                        return _buildBadgeIcon(
                          selectedIndex == 2 ? Icons.notifications : Icons.notifications_none,
                          unreadNotifications,
                        );
                      },
                    ),
                    label: context.tx('Alerts'),
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(selectedIndex == 3 ? Icons.favorite : Icons.favorite_border),
                    label: context.tx('Feedback'),
                  ),
                  BottomNavigationBarItem(
                    icon: StreamBuilder<DocumentSnapshot>(
                      stream: firestoreService.getUserStream(),
                      builder: (context, snapshot) {
                        String? profileImage;
                        if (snapshot.hasData && snapshot.data!.exists) {
                          final data = snapshot.data!.data() as Map<String, dynamic>?;
                          profileImage = data?['profileImage'];
                        }

                        final avatarImg = ImageUtils.safeImageProvider(profileImage);

                        return Container(
                          padding: selectedIndex == 4 ? const EdgeInsets.all(1.5) : EdgeInsets.zero,
                          decoration: BoxDecoration(
                            border: selectedIndex == 4
                                ? Border.all(color: Colors.white, width: 1.5)
                                : null,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 10.5,
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                            backgroundImage: avatarImg,
                            child: avatarImg == null
                                ? const Icon(Icons.person, color: Colors.white, size: 14)
                                : null,
                          ),
                        );
                      },
                    ),
                    label: 'Profile',
                  ),
                ],
                currentIndex: selectedIndex,
                selectedItemColor: Colors.white,
                unselectedItemColor: Colors.white.withOpacity(0.65),
                showSelectedLabels: false,
                showUnselectedLabels: false,
                type: BottomNavigationBarType.fixed,
                onTap: (index) => _navigateToRoute(context, index),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadgeIcon(IconData icon, int count) {
    return SizedBox(
      width: 26,
      height: 24,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(child: Icon(icon, size: 21)),
          if (count > 0)
            Positioned(
              right: -5,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.orange.shade700,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF1B5E57), width: 1.2),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 3),
                  ],
                ),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                child: Text(
                  '$count',
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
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

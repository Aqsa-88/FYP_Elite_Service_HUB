import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../widgets/app_motion.dart';
import 'user_custom_nav_bar.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final int _selectedIndex = 2; // Notification tab
  final FirestoreService _firestoreService = FirestoreService();

  void _handleNotificationTap(String id, Map<String, dynamic> data, bool isRead) {
    if (!isRead) _firestoreService.markNotificationAsRead(id);
    final type = (data['type'] ?? '').toString().toLowerCase();
    if (type == 'chat') {
      Navigator.pushReplacementNamed(context, '/MessageListScreen');
    } else if (type == 'booking' ||
        type == 'payment' ||
        type == 'reschedule' ||
        type == 'complaint' ||
        type == 'complaint_status') {
      Navigator.pushNamed(context, '/ActiveBooking');
    } else if (type == 'feedback') {
      Navigator.pushReplacementNamed(context, '/Feedback');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(
        context,
        title: "Notifications",
        showBack: false,
        actions: [
          TextButton.icon(
            onPressed: () async {
              try {
                await _firestoreService.markAllNotificationsAsRead();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All notifications marked as read')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not update notifications: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            icon: const Icon(Icons.done_all, size: 18, color: AppColors.primary),
            label: Text(
              context.tx('Mark all read'),
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
            stream: _firestoreService.getNotificationsSorted(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      "Unable to load notifications: ${snapshot.error}",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: Colors.red),
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const AppSkeletonList(count: 5, cardHeight: 82);
              }
              final docs = snapshot.data ?? [];

              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text(
                        context.tx("No notifications yet"),
                        style: GoogleFonts.poppins(color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  return AppFadeSlideIn(
                    index: index,
                    child: _buildNotificationCard(doc.id, doc.data()),
                  );
                },
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: (index) {},
      ),
    );
  }

  Widget _buildNotificationCard(String id, Map<String, dynamic> data) {
    final bool isRead = data['isRead'] ?? false;
    final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
    final timeStr = DateFormat('dd MMM, hh:mm a').format(timestamp);

    return InkWell(
      onTap: () => _handleNotificationTap(id, data, isRead),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isRead
              ? AppTheme.surfaceColor(context)
              : AppTheme.mintSurfaceColor(context).withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF00675B).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                data['type'] == 'chat' ? Icons.message : Icons.notifications,
                color: const Color(0xFF00675B),
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          data['title'] ?? 'Notification',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timeStr,
                        style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
                      ),
                      IconButton(
                        tooltip: 'Delete notification',
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.only(left: 6),
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                        onPressed: () => _firestoreService.deleteNotification(id),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    data['body'] ?? '',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppTheme.textColor(context),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

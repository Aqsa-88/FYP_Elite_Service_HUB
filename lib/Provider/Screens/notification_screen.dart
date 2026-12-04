import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../widgets/app_motion.dart';
import 'custom_nav_bar.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final int _selectedIndex = 2;
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
            icon: Icon(Icons.done_all, size: 18, color: AppTheme.accentColor(context)),
            label: Text(
              context.tx('Mark all read'),
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.accentColor(context),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              _buildSearchBar(),
              const SizedBox(height: 10),
              Expanded(
                child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
                  stream: _firestoreService.getNotificationsSorted(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          "Error loading notifications: ${snapshot.error}",
                          style: GoogleFonts.poppins(color: Colors.red),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const AppSkeletonList(count: 5, cardHeight: 82);
                    }
                    final allDocs = snapshot.data ?? [];
                    final docs = _searchQuery.isEmpty
                        ? allDocs
                        : allDocs.where((doc) {
                            final d = doc.data();
                            final title = (d['title'] ?? '').toString().toLowerCase();
                            final body = (d['body'] ?? '').toString().toLowerCase();
                            return title.contains(_searchQuery) || body.contains(_searchQuery);
                          }).toList();
                    
                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          "No notifications found.",
                          style: GoogleFonts.poppins(color: Colors.grey),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        return _buildNotificationCard(doc.id, doc.data());
                      },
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
        onItemTapped: (index) {},
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        style: TextStyle(color: AppTheme.textColor(context)),
        decoration: InputDecoration(
          hintText: "Search Notifications",
          hintStyle: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context), fontSize: 14),
          prefixIcon: Icon(Icons.search, color: AppTheme.mutedTextColor(context)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(String id, Map<String, dynamic> data) {
    final bool isRead = data['isRead'] ?? false;
    final timestamp = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
    final timeStr = DateFormat('dd MMM, hh:mm a').format(timestamp);

    return InkWell(
      onTap: () {
        if (!isRead) _firestoreService.markNotificationAsRead(id);
        final type = (data['type'] ?? '').toString().toLowerCase();
        if (type == 'chat') {
          Navigator.pushReplacementNamed(context, '/message');
        } else if (type == 'booking' ||
            type == 'payment' ||
            type == 'reschedule' ||
            type == 'complaint') {
          Navigator.pushNamed(context, '/booking_details_service');
        } else if (type == 'feedback') {
          Navigator.pushReplacementNamed(context, '/feedback');
        } else if (type == 'service_status' || type == 'boost') {
          Navigator.pushNamed(context, '/approve_services');
        } else if (type == 'payout_status') {
          Navigator.pushNamed(context, '/transaction_history');
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isRead ? AppTheme.surfaceColor(context) : AppTheme.mintSurfaceColor(context),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: AppTheme.borderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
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
                      fontSize: 15,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  timeStr,
                  style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.mutedTextColor(context)),
                ),
                IconButton(
                  tooltip: 'Delete notification',
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.only(left: 6),
                  icon: Icon(Icons.delete_outline, size: 18, color: AppTheme.mutedTextColor(context)),
                  onPressed: () => _firestoreService.deleteNotification(id),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              data['body'] ?? '',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppTheme.textColor(context),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


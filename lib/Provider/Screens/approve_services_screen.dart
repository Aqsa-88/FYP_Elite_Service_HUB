import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/utils/validators.dart';

class ApproveServicesScreen extends StatefulWidget {
  const ApproveServicesScreen({super.key});

  @override
  State<ApproveServicesScreen> createState() => _ApproveServicesScreenState();
}

class _ApproveServicesScreenState extends State<ApproveServicesScreen> {
  final Color primaryColor = const Color(0xFF00675B);
  final Color pendingColor = const Color(0xFFE6A700);
  final Color rejectedColor = Colors.red;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _cachedUid;
  late Stream<List<ServiceModel>> _servicesStream;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Please Login")));
    if (_cachedUid != user.uid) {
      _cachedUid = user.uid;
      _servicesStream = FirestoreService().getProviderServices(user.uid);
    }

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: context.tx("Service Approvals")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: _buildSearchBar(),
          ),
          Expanded(
            child: StreamBuilder<List<ServiceModel>>(
              stream: _servicesStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      "Unable to load services: ${snapshot.error}",
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(child: Text(context.tx("No services found.")));
                }

                final services = _searchQuery.isEmpty
                    ? snapshot.data!
                    : snapshot.data!
                        .where((s) =>
                            s.title.toLowerCase().contains(_searchQuery) ||
                            s.categoryId.toLowerCase().contains(_searchQuery))
                        .toList();
                if (services.isEmpty) {
                  return Center(child: Text(context.tx("No matching services found.")));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: services.length,
                  itemBuilder: (context, index) {
                    return AppFadeSlideIn(
                      index: index,
                      child: _AnimatedServiceCard(
                        service: services[index],
                        primaryColor: primaryColor,
                        pendingColor: pendingColor,
                        rejectedColor: rejectedColor,
                        onDelete: () async {
                           await FirestoreService().deleteService(services[index].id);
                           if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Service Deleted Successfully"), backgroundColor: Colors.red),
                              );
                           }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Chat with Admin Button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final adminUid = await FirestoreService().getAdminUid();
                    if (adminUid != null) {
                      if (mounted) {
                        Navigator.pushNamed(context, '/ChatScreen', arguments: {
                          'receiverId': adminUid,
                          'receiverName': 'Admin',
                        });
                      }
                    } else {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Admin account not found. Please try again later.")),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: Text(context.tx("Chat with Admin"), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(color: AppTheme.canvasColor(context), borderRadius: BorderRadius.circular(10)),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        style: TextStyle(color: AppTheme.textColor(context)),
        decoration: InputDecoration(
          hintText: context.tx("Search Services"),
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// ANIMATED SERVICE CARD WITH HOVER & LOGIC
// ---------------------------------------------------------
class _AnimatedServiceCard extends StatefulWidget {
  final ServiceModel service;
  final Color primaryColor;
  final Color pendingColor;
  final Color rejectedColor;
  final VoidCallback onDelete;

  const _AnimatedServiceCard({
    required this.service,
    required this.primaryColor,
    required this.pendingColor,
    required this.rejectedColor,
    required this.onDelete,
  });

  @override
  State<_AnimatedServiceCard> createState() => _AnimatedServiceCardState();
}

class _AnimatedServiceCardState extends State<_AnimatedServiceCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    String statusText;

    // Map String status to UI properties
    String status = widget.service.approvedStatus ?? 'Pending';
    
    if (status == 'Approved' || status == 'Active') {
      statusColor = widget.primaryColor;
      statusText = context.tx("Active");
    } else if (status == 'Rejected') {
      statusColor = widget.rejectedColor;
      statusText = context.tx("Rejected");
    } else {
      statusColor = widget.pendingColor;
      statusText = context.tx("Pending Approval");
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(16),
        transform: _isHovered ? Matrix4.translationValues(0, -3, 0) : Matrix4.identity(),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: _isHovered ? widget.primaryColor : AppTheme.borderColor(context)),
          boxShadow: [
            BoxShadow(
              color: _isHovered ? Colors.black12 : Colors.black.withOpacity(0.05),
              blurRadius: _isHovered ? 12 : 5,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.service.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              "Category: ${widget.service.categoryId}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 4),
            Text(
              "Price: ${AppValidators.formatPkr(widget.service.price)}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text("Status : ", style: TextStyle(fontWeight: FontWeight.w600)),
                Text(statusText, style: TextStyle(fontWeight: FontWeight.bold, color: statusColor)),
              ],
            ),
            if (status == 'Rejected' &&
                widget.service.rejectionReason != null &&
                widget.service.rejectionReason!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  "Admin Reason: ${widget.service.rejectionReason}",
                  style: TextStyle(color: Colors.red.shade800, fontSize: 12.5, fontWeight: FontWeight.w500),
                ),
              ),
            ],
            const Divider(height: 25),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final adminUid = await FirestoreService().getAdminUid();
                    if (!context.mounted) return;
                    if (adminUid == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Admin account not found. Please try again later.")),
                      );
                      return;
                    }
                    Navigator.pushNamed(context, '/ChatScreen', arguments: {
                      'receiverId': adminUid,
                      'receiverName': 'Admin Support',
                      'serviceId': widget.service.id,
                      'serviceTitle': widget.service.title,
                    });
                  },
                  icon: const Icon(Icons.support_agent_rounded, size: 16),
                  label: const Text("Message Admin", style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: widget.primaryColor,
                    side: BorderSide(color: widget.primaryColor),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
                // Edit Button: Only shows if NOT active (Approved)
                if (status != 'Approved' && status != 'Active')
                  AnimatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/add_services', arguments: widget.service);
                    },
                    text: "Edit",
                    color: widget.primaryColor,
                    width: 82,
                    height: 36,
                    fontSize: 12,
                  ),
                // Delete Button
                AnimatedButton(
                  onPressed: () async {
                    final ok = await AppDialogs.confirm(
                      context: context,
                      title: "Delete Service",
                      message: 'Are you sure you want to delete "${widget.service.title}"?',
                      confirmText: "Yes, Delete",
                      cancelText: "No",
                      icon: Icons.delete_outline_rounded,
                      accentColor: widget.rejectedColor,
                    );
                    if (ok) widget.onDelete();
                  },
                  text: "Delete",
                  color: widget.rejectedColor,
                  width: 84,
                  height: 36,
                  fontSize: 12,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
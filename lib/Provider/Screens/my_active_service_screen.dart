import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/utils/image_utils.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/theme/app_theme.dart';

class MyActiveServiceScreen extends StatefulWidget {
  const MyActiveServiceScreen({super.key});

  @override
  State<MyActiveServiceScreen> createState() => _MyActiveServiceScreenState();
}

class _MyActiveServiceScreenState extends State<MyActiveServiceScreen> {
  final Color primaryColor = const Color(0xFF00675B); // Teal
  final Color pendingColor = const Color(0xFFE6A700); // Orange
  final Color activeColor = const Color(0xFF00C853); // Green
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _cachedUid;
  late Stream<List<ServiceModel>> _servicesStream;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Deactivate Popups (Exact as your original) ---
  void _showDeactivateConfirmation(BuildContext context, ServiceModel service) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text("Deactivate Service", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
          content: const Text("Are you sure you want to deactivate this service?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await FirestoreService().deactivateService(service.id);
                  if (mounted) _showDeactivateSuccess(this.context);
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to deactivate: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text("Yes, Deactivate", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showDeactivateSuccess(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        Future.delayed(const Duration(seconds: 2), () {
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        });
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 60),
              const SizedBox(height: 15),
              const Text("Your service has been deactivated", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              const LinearProgressIndicator(color: Colors.red),
            ],
          ),
        );
      },
    );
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
      appBar: AppTheme.buildAppBar(context, title: "My Active Services"),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            _buildSearchBar(),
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
                    return const Center(child: Text("No services found."));
                  }

                  // Filter to show ONLY live Active & Approved services
                  final activeServices = snapshot.data!
                      .where((s) {
                        final st = (s.approvedStatus ?? '').trim().toLowerCase();
                        final isLive = s.isActive && (st == 'approved' || st == 'active');
                        return isLive &&
                            (_searchQuery.isEmpty ||
                                s.title.toLowerCase().contains(_searchQuery) ||
                                s.categoryId.toLowerCase().contains(_searchQuery));
                      })
                      .toList();

                  if (activeServices.isEmpty) {
                    return const Center(child: Text("No active services found."));
                  }

                  return ListView.builder(
                    itemCount: activeServices.length,
                    itemBuilder: (context, index) {
                      return _HoverServiceCard(
                        service: activeServices[index],
                        primaryColor: primaryColor,
                        pendingColor: pendingColor,
                        activeColor: activeColor,
                        onDeactivate: () => _showDeactivateConfirmation(context, activeServices[index]),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: AppTheme.canvasColor(context), borderRadius: BorderRadius.circular(10)),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        style: TextStyle(color: AppTheme.textColor(context)),
        decoration: const InputDecoration(
          hintText: "Search Services",
          prefixIcon: Icon(Icons.search),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// --- Hover Service Card ---
class _HoverServiceCard extends StatefulWidget {
  final ServiceModel service;
  final Color primaryColor;
  final Color pendingColor;
  final Color activeColor;
  final VoidCallback onDeactivate;

  const _HoverServiceCard({
    required this.service,
    required this.primaryColor,
    required this.pendingColor,
    required this.activeColor,
    required this.onDeactivate,
  });

  @override
  State<_HoverServiceCard> createState() => _HoverServiceCardState();
}

class _HoverServiceCardState extends State<_HoverServiceCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color statusColor = (widget.service.approvedStatus == 'Pending') ? widget.pendingColor : widget.activeColor;
    String status = widget.service.approvedStatus ?? 'Unknown';

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(12),
        // HOVER EFFECT: Lift up and Scale
        transform: _isHovered ? Matrix4.translationValues(0, -5, 0) : Matrix4.identity(),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: _isHovered ? widget.primaryColor : AppTheme.borderColor(context), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _isHovered ? Colors.black12 : Colors.black.withOpacity(0.05),
              blurRadius: _isHovered ? 15 : 5,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // --- SLOW FADE-IN IMAGE ---
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _buildServiceImage(widget.service),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.service.categoryId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: widget.primaryColor, fontSize: 12.5, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.service.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppValidators.formatPkr(widget.service.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: statusColor, fontSize: 13.5, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Text(widget.service.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text("Status :", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    status,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: statusColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // --- BUTTON LOGIC ---
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  AnimatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/add_services', arguments: widget.service);
                    },
                    text: "Edit",
                    color: Colors.orange.shade700,
                    width: 92,
                    height: 36,
                    fontSize: 12,
                  ),
                  _actionBtn("Deactivate", Icons.cancel, Colors.red.shade700, widget.onDeactivate),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color col, VoidCallback tap) {
    return AnimatedButton(
      onPressed: tap,
      text: label,
      color: col,
      width: 112,
      height: 36,
      fontSize: 12,
    );
  }

  Widget _buildServiceImage(ServiceModel service) {
    final source = (service.imageBase64 != null && service.imageBase64!.isNotEmpty)
        ? service.imageBase64
        : service.imageUrl;
    return ImageUtils.buildImage(
      source,
      width: 80,
      height: 80,
      fallback: _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: 80,
      height: 80,
      color: Colors.grey.shade200,
      child: const Icon(Icons.broken_image, color: Colors.grey),
    );
  }
}
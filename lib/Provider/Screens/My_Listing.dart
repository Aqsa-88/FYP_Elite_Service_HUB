import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/utils/image_utils.dart';
import 'package:elite_services_hub/utils/validators.dart';

// 1. PROVIDER LISTING MODEL - Replaced by ServiceModel from elite_services_hub/models/service_model.dart

class MyListingScreen extends StatefulWidget {
  const MyListingScreen({super.key});

  @override
  State<MyListingScreen> createState() => _MyListingScreenState();
}

class _MyListingScreenState extends State<MyListingScreen> {
  final Color tealColor = const Color(0xFF00675B);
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
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please Login")));
    }
    if (_cachedUid != user.uid) {
      _cachedUid = user.uid;
      _servicesStream = FirestoreService().getProviderServices(user.uid);
    }

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: context.tx("My Listings")),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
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
                          "Unable to load listings: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final allServices = snapshot.data ?? [];
                    final services = _searchQuery.isEmpty
                        ? allServices
                        : allServices
                            .where((s) =>
                                s.title.toLowerCase().contains(_searchQuery) ||
                                s.categoryId.toLowerCase().contains(_searchQuery))
                            .toList();
                    if (services.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.storefront_outlined, size: 54, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                context.tx("No listings found."),
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                context.tx("Create your first service listing to reach customers."),
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 16),
                              AnimatedButton(
                                onPressed: () => Navigator.pushNamed(context, '/add_services'),
                                text: context.tx("Add First Service"),
                                color: tealColor,
                                width: 190,
                                height: 42,
                                fontSize: 13.5,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      itemCount: services.length,
                      itemBuilder: (context, index) {
                        return AppFadeSlideIn(
                          index: index,
                          child: _AnimatedListingCard(
                            listing: services[index],
                            tealColor: tealColor,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      decoration: BoxDecoration(
        color: AppTheme.canvasColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        decoration: InputDecoration(
          hintText: "Search Services",
          border: InputBorder.none,
          prefixIcon: Icon(Icons.search, color: AppTheme.mutedTextColor(context)),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// 2. ANIMATED LISTING CARD (Hover/Touch Move Logic)
// ---------------------------------------------------------
class _AnimatedListingCard extends StatefulWidget {
  final ServiceModel listing;
  final Color tealColor;

  const _AnimatedListingCard({required this.listing, required this.tealColor});

  @override
  State<_AnimatedListingCard> createState() => _AnimatedListingCardState();
}

class _AnimatedListingCardState extends State<_AnimatedListingCard> {
  bool _isHovered = false; // Hover state track karne ke liye

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) { if (mounted) setState(() => _isHovered = true); },
        onTapUp: (_) { if (mounted) setState(() => _isHovered = false); },
        onTapCancel: () { if (mounted) setState(() => _isHovered = false); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          // Hover hone par card thoda upar move (translate) hoga aur zoom feel dega
          transform: _isHovered
              ? (Matrix4.translationValues(0, -5, 0)..scale(1.02))
              : Matrix4.identity(),
          margin: const EdgeInsets.only(bottom: 20),
          child: Card(
            elevation: _isHovered ? 12 : 4, // Shadow bhi change hogi
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.listing.categoryId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // IMAGE SECTION: Load Slowly Animation
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 96, height: 96,
                          child: _buildListingImage(widget.listing),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // DETAILS SECTION
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.listing.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppValidators.formatPkr(widget.listing.price),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: widget.tealColor),
                            ),
                            const SizedBox(height: 4),
                            _buildIconText(Icons.location_on, widget.listing.location),
                            _buildIconText(
                              Icons.schedule,
                              (widget.listing.timeRange != null && widget.listing.timeRange!.trim().isNotEmpty)
                                  ? widget.listing.timeRange!
                                  : 'Flexible hours',
                            ),
                            if (widget.listing.availableDays != null && widget.listing.availableDays!.trim().isNotEmpty)
                              _buildIconText(Icons.calendar_today, widget.listing.availableDays!),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(widget.listing.description, style: const TextStyle(fontSize: 13, color: AppColors.textMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
                  if ((widget.listing.approvedStatus ?? '').toLowerCase() == 'rejected' &&
                      (widget.listing.rejectionReason ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        "Admin Reason: ${widget.listing.rejectionReason}",
                        style: const TextStyle(fontSize: 12, color: AppColors.danger, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (widget.listing.requestedBoostDays > 0 && !widget.listing.isFeatured) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "Requested ${widget.listing.requestedBoostDays}-Day Boost (Unlocks after Approval)",
                        style: const TextStyle(fontSize: 11.5, color: AppColors.warning, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // BUTTONS SECTION
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AnimatedButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/add_services', arguments: widget.listing);
                        },
                        text: context.tx("Edit"),
                        color: AppColors.warning,
                        width: 92,
                        height: 38,
                        fontSize: 12.5,
                      ),
                      AnimatedButton(
                        onPressed: () {
                          _showDeleteDialog(context);
                        },
                        text: context.tx("Delete"),
                        color: AppColors.danger,
                        width: 92,
                        height: 38,
                        fontSize: 12.5,
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final adminUid = await FirestoreService().getAdminUid();
                          if (!context.mounted) return;
                          if (adminUid == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Admin account not found right now.")),
                            );
                            return;
                          }
                          Navigator.pushNamed(context, '/ChatScreen', arguments: {
                            'receiverId': adminUid,
                            'receiverName': 'Admin Support',
                            'serviceId': widget.listing.id,
                            'serviceTitle': widget.listing.title,
                          });
                        },
                        icon: const Icon(Icons.support_agent_rounded, size: 15),
                        label: Text(context.tx("Message Admin"), style: const TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: widget.tealColor,
                          side: BorderSide(color: widget.tealColor),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // PROCEED BUTTON (Post-Approval Boost Activation)
                  Builder(
                    builder: (ctx) {
                      final st = (widget.listing.approvedStatus ?? '').trim().toLowerCase();
                      final isApproved = widget.listing.isActive && (st == 'approved' || st == 'active');
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 230),
                          child: AnimatedButton(
                            onPressed: isApproved
                                ? () => Navigator.pushNamed(ctx, '/activation_ads', arguments: widget.listing)
                                : null,
                            text: !isApproved
                                ? context.tx("Awaiting Approval to Boost")
                                : (widget.listing.hasActiveBoost
                                    ? context.tx("Boosted • Renew Ad")
                                    : (widget.listing.isFeatured
                                        ? context.tx("Boost Expired • Renew")
                                        : context.tx("Boost / Activate Ad"))),
                            color: widget.tealColor,
                            width: double.infinity,
                            height: 40,
                            fontSize: 12.5,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListingImage(ServiceModel listing) {
    final source = (listing.imageBase64 != null && listing.imageBase64!.isNotEmpty)
        ? listing.imageBase64
        : listing.imageUrl;
    return ImageUtils.buildImage(
      source,
      fallback: Container(
        color: Colors.grey[200],
        child: const Center(child: Icon(Icons.image, size: 40, color: Colors.grey)),
      ),
    );
  }

  Widget _buildIconText(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: Colors.grey),
          ),
        ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context) async {
    final ok = await AppDialogs.confirm(
      context: context,
      title: "Delete Service?",
      message: 'Are you sure you want to delete "${widget.listing.title}"?',
      confirmText: "Yes, Delete",
      cancelText: "No",
      icon: Icons.delete_outline_rounded,
      accentColor: AppColors.danger,
    );
    if (ok) {
      await FirestoreService().deleteService(widget.listing.id);
    }
  }
}

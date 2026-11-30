import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/utils/image_utils.dart';

// 1. PROVIDER LISTING MODEL - Replaced by ServiceModel from elite_services_hub/models/service_model.dart

class MyListingScreen extends StatefulWidget {
  const MyListingScreen({super.key});

  @override
  State<MyListingScreen> createState() => _MyListingScreenState();
}

class _MyListingScreenState extends State<MyListingScreen> {
  final Color tealColor = const Color(0xFF00675B);
  final Color greyBg = const Color(0xFFF0F0F0);
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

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

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("My Listing", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black)),
      ),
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
                  stream: FirestoreService().getProviderServices(user.uid),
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
                      return const Center(child: Text("No listings found."));
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      itemCount: services.length,
                      itemBuilder: (context, index) {
                        return _AnimatedListingCard(
                          listing: services[index],
                          tealColor: tealColor,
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
      decoration: BoxDecoration(color: greyBg, borderRadius: BorderRadius.circular(10)),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        decoration: const InputDecoration(
          hintText: "Search Services",
          border: InputBorder.none,
          prefixIcon: Icon(Icons.search, color: Colors.grey),
          contentPadding: EdgeInsets.symmetric(vertical: 14),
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
                  Text(widget.listing.categoryId, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // IMAGE SECTION: Load Slowly Animation
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 100, height: 100,
                          child: _buildListingImage(widget.listing),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // DETAILS SECTION
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.listing.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(widget.listing.price, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: widget.tealColor)),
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
                  Text(widget.listing.description, style: const TextStyle(fontSize: 13, color: Colors.black87), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 15),
                  // BUTTONS SECTION
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // EDIT BUTTON
                      AnimatedButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/add_services', arguments: widget.listing);
                        },
                        text: "Edit",
                        color: Colors.orange.shade700,
                        width: 100,
                        height: 40,
                        fontSize: 13,
                      ),
                      const SizedBox(width: 10),
                      // DELETE BUTTON
                      AnimatedButton(
                        onPressed: () {
                          _showDeleteDialog(context);
                        },
                        text: "Delete",
                        color: Colors.red,
                        width: 100,
                        height: 40,
                        fontSize: 13,
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  // PROCEED BUTTON (Activation/Ads)
                  Align(
                    alignment: Alignment.center,
                    child: AnimatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/activation_ads', arguments: widget.listing);
                      },
                      text: widget.listing.hasActiveBoost
                          ? "Boosted • Renew Ad"
                          : (widget.listing.isFeatured ? "Boost Expired • Renew" : "Boost / Activate Ad"),
                      color: widget.tealColor,
                      width: 210,
                      height: 40,
                      fontSize: 13,
                    ),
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
        Text(text, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Service?"),
        content: const Text("Are you sure you want to delete this listing?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("No")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await FirestoreService().deleteService(widget.listing.id);
            },
            child: const Text("Yes, Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

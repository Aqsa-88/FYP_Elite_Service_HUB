import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'custom_nav_bar.dart';
// ---------------------------------------------------------
// 1. GLOBAL DATA STORE (Simple way to sync listings)
// ---------------------------------------------------------
// Jab aap naya item add karenge, is list mein add karein
List<Service> globalListings = [
  Service(
    id: '1',
    category: 'Photography',
    title: 'Event Photographer',
    price: '15000',
    priceType: 'Event',
    imageUrl:
        "https://images.unsplash.com/photo-1516035069371-29a1b244cc32?q=80&w=500",
  ),
  Service(
    id: '2',
    category: 'Travel',
    title: 'Lahore to Multan',
    price: '15000',
    priceType: 'ticket',
    imageUrl:
        "https://images.unsplash.com/photo-1516035069371-29a1b244cc32?q=80&w=500",
  ),
];

class Service {
  final String id, category, title, price, priceType, imageUrl;
  Service({
    required this.id,
    required this.category,
    required this.title,
    required this.price,
    required this.priceType,
    required this.imageUrl,
  });

  String get formattedPrice => 'PKR $price/$priceType';
}

class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends State<ProviderDashboardScreen> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  final Color primaryTeal = const Color(0xFF00675B);

  // Function to refresh state when coming back from other screens
  void _refreshData() {
    setState(() {});
  }

  void _goTo(String routeName) async {
    // Wait for result/back navigation and then refresh dashboard
    await Navigator.pushNamed(context, routeName);
    _refreshData();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please Login")));
    }

    return StreamBuilder<List<ServiceModel>>(
      stream: FirestoreService().getProviderServices(user.uid),
      builder: (context, snapshot) {
        final services = snapshot.data ?? [];
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: FirestoreService().getProviderBookings(),
          builder: (context, bookingSnapshot) {
            final bookingCount = bookingSnapshot.data?.length ?? 0;

            return StreamBuilder<List<TransactionModel>>(
              stream: FirestoreService().getTransactions(),
              builder: (context, transactionSnapshot) {
                final transactions = transactionSnapshot.data ?? [];
                final bookings = bookingSnapshot.data ?? [];
                final uniqueCustomersCount = bookings
                    .map((b) => b['userId']?.toString() ?? '')
                    .where((id) => id.isNotEmpty)
                    .toSet()
                    .length;
                final totalEarnings = transactions.fold<double>(
                  0,
                  (sum, t) =>
                      sum +
                      (double.tryParse(t.amount.replaceAll(RegExp(r'[^0-9.]'), '')) ??
                          0),
                );
                final reviewServices = services
                    .where((s) => s.approvedStatus != 'Approved')
                    .take(2)
                    .toList();

                // Calculate Counts
                final pendingServicesCount = services.where((s) => s.approvedStatus == 'Pending').length;
                final activeServicesCount = services.where((s) => s.approvedStatus == 'Approved').length;

                return Scaffold(
                  backgroundColor: Colors.white,
                  appBar: AppBar(
                    automaticallyImplyLeading: false,
                    title: const Text(
                      "Welcome",
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                    backgroundColor: Colors.white,
                    elevation: 0,
                    actions: [
                      IconButton(
                        onPressed: () => _goTo('/notification'),
                        icon: const Icon(Icons.notifications_none, color: Colors.black),
                      ),
                    ],
                  ),
                  body: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Stack(
                        children: [
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            // Tiles
                            _buildCompactStatTile(
                              "My Listings",
                              services.length,
                              '/details_services',
                            ),
                            _buildCompactStatTile(
                              "Booking Details",
                              bookingCount,
                              '/booking_details_service',
                            ),
                            _buildCompactStatTile(
                              "Approve Services",
                              pendingServicesCount,
                              '/approve_services',
                            ),
                            _buildCompactStatTile(
                              "My Active Service",
                              activeServicesCount, // Showing Approved/Active services count
                              '/my_active_service',
                            ),
                            _buildCompactStatTile("Payments", transactions.length, '/transaction_history'),

                        const SizedBox(height: 20),
                        const Text(
                          "Summary Cards",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),

                        // Horizontal Summary (Live Firestore Data)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              _buildSummaryCard("👥 Unique Customers", "$uniqueCustomersCount"),
                              _buildSummaryCard("📦 Total Bookings", "$bookingCount"),
                              _buildSummaryCard("💰 Total Earnings", "PKR ${totalEarnings.toInt()}"),
                              _buildSummaryCard(
                                "🛠 Total Services",
                                "${services.length}",
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 25),
                        _buildSectionHeader("My Listing", '/details_services'),

                        if (isLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (services.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(20.0),
                            child: Center(child: Text("No services added yet.")),
                          )
                        else
                          ...services.take(2).map(
                            (s) => _buildAnimatedImageCardWithModel(s, '/details_services'),
                          ),

                        const SizedBox(height: 15),
                        _buildSectionHeader("Approve Services", '/approve_services'),
                        if (reviewServices.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12.0),
                            child: Text("No pending or rejected services.", style: TextStyle(color: Colors.grey)),
                          )
                        else
                          ...reviewServices.map((s) {
                            final st = s.approvedStatus ?? 'Pending';
                            return _buildAnimatedStatusCard(
                              s.title,
                              s.categoryId,
                              st == 'Rejected' ? 'Rejected' : 'Pending Approval',
                              st == 'Rejected' ? Colors.red : Colors.orange,
                              '/approve_services',
                            );
                          }),

                        const SizedBox(height: 15),
                        _buildSectionHeader(
                          "Transaction History",
                          '/transaction_history',
                        ),
                        if (transactions.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12.0),
                            child: Text("No transactions yet.", style: TextStyle(color: Colors.grey)),
                          )
                        else
                          ...transactions.take(1).map(
                            (t) => _buildAnimatedStatusCard(
                              t.title,
                              "Amount : PKR ${t.amount}",
                              t.status,
                              t.status == 'Completed' ? Colors.green : Colors.orange,
                              '/transaction_history',
                            ),
                          ),

                        const SizedBox(height: 110),
                      ],
                    ),
                  ),

                  // Add Button
                  Positioned(
                    bottom: 16,
                    left: 20,
                    right: 20,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: AnimatedButton(
                          onPressed: () => _goTo('/add_services'),
                          text: "Add New Services",
                          color: primaryTeal,
                          height: 44,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ),
              ),
              bottomNavigationBar: CustomNavBar(
                selectedIndex: _selectedIndex,
                onItemTapped: _onItemTapped,
              ),
            );
          },
        );
          },
        );
      },
    );
  }

  // --- WIDGETS ---

  Widget _buildSectionHeader(String title, String route) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          GestureDetector(
            onTap: () => _goTo(route),
            child: const Text(
              "See All",
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedImageCardWithModel(ServiceModel s, String route) {
    return _HoverWrapper(
      builder: (isHovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHovered ? primaryTeal : Colors.grey.shade200,
          ),
          boxShadow: [
            BoxShadow(
              color: isHovered
                  ? Colors.black12
                  : Colors.black.withOpacity(0.02),
              blurRadius: isHovered ? 12 : 5,
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _buildServiceImage(s, 80, 60),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    "PKR ${s.price}",
                    style: const TextStyle(color: Colors.blue, fontSize: 12),
                  ),
                ],
              ),
            ),
            _viewDetailsButton(route),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedStatusCard(
    String title,
    String sub,
    String status,
    Color statusColor,
    String route,
  ) {
    return _HoverWrapper(
      builder: (isHovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHovered
                ? primaryTeal.withOpacity(0.5)
                : Colors.grey.shade200,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                Text(
                  "Status : $status",
                  style: TextStyle(
                    fontSize: 12,
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            _viewDetailsButton(route),
          ],
        ),
      ),
    );
  }

  Widget _viewDetailsButton(String route) {
    return InkWell(
      onTap: () => _goTo(route),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: primaryTeal,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          "view Details",
          style: TextStyle(color: Colors.white, fontSize: 10),
        ),
      ),
    );
  }

  Widget _buildCompactStatTile(String title, int count, String route) =>
      _buildAnimatedStatusCard(
        title,
        "Quick access",
        "$count",
        primaryTeal,
        route,
      );

  Widget _buildSummaryCard(String title, String value) {
    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11),
          ),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // Helper method to build service image from base64 or URL
  Widget _buildServiceImage(ServiceModel service, double width, double height) {
    // Try base64 first (new method)
    if (service.imageBase64 != null && service.imageBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(service.imageBase64!);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            width: width,
            height: height,
            color: Colors.grey.shade200,
            child: const Icon(Icons.image_not_supported),
          ),
        );
      } catch (e) {
        debugPrint("Error decoding base64 image: $e");
      }
    }
    
    // Fallback to URL (old method)
    if (service.imageUrl != null && service.imageUrl!.isNotEmpty) {
      return Image.network(
        service.imageUrl!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: Colors.grey.shade200,
          child: const Icon(Icons.image_not_supported),
        ),
      );
    }
    
    // No image available
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image),
    );
  }
}

// ---------------------------------------------------------
// HOVER WRAPPER
// ---------------------------------------------------------
class _HoverWrapper extends StatefulWidget {
  final Widget Function(bool isHovered) builder;
  const _HoverWrapper({required this.builder, super.key});
  @override
  State<_HoverWrapper> createState() => _HoverWrapperState();
}

class _HoverWrapperState extends State<_HoverWrapper> {
  bool _isHovered = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isHovered = true),
        onTapUp: (_) => setState(() => _isHovered = false),
        onTapCancel: () => setState(() => _isHovered = false),
        child: widget.builder(_isHovered),
      ),
    );
  }
}

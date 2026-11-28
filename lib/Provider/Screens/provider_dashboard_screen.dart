import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/models/complaint.dart';
import 'package:elite_services_hub/services/auth_service.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'custom_nav_bar.dart';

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
                return StreamBuilder<List<Complaint>>(
                  stream: FirestoreService().getProviderComplaints(providerId: user.uid),
                  builder: (context, complaintSnapshot) {
                    final complaints = complaintSnapshot.data ?? [];
                    final transactions = transactionSnapshot.data ?? [];
                    final bookings = bookingSnapshot.data ?? [];
                    final uniqueCustomersCount = bookings
                        .map((b) => b['userId']?.toString() ?? '')
                        .where((id) => id.isNotEmpty)
                        .toSet()
                        .length;
                    final totalEarnings = AppValidators.calculateProviderEarnings(
                      transactions.map((t) => (
                            title: t.title,
                            amount: t.amount,
                            userId: t.userId,
                            providerId: t.providerId,
                            status: t.status,
                          )),
                      user.uid,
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
                            tooltip: "Disputes & Complaints",
                            onPressed: () => _showComplaintsSheet(context, user.uid),
                            icon: const Icon(Icons.report_problem_outlined, color: Colors.black),
                          ),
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
                                if (!user.emailVerified) ...[
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.amber.shade400),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.mark_email_unread_outlined, color: Colors.amber.shade900, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "Email Unverified",
                                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Colors.amber.shade900),
                                              ),
                                              const Text(
                                                "Verify your email to secure your account recovery.",
                                                style: TextStyle(fontSize: 11, color: Colors.black87),
                                              ),
                                            ],
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            final ok = await AuthService().refreshEmailVerificationStatus();
                                            if (context.mounted) {
                                              setState(() {});
                                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                                content: Text(ok
                                                    ? "Email verified! Thank you."
                                                    : "Not verified yet. Please click the link in your email."),
                                              ));
                                            }
                                          },
                                          child: const Text("Check", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            try {
                                              await AuthService().resendEmailVerification();
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                                    content: Text("Verification email sent! Check your inbox/spam folder.")));
                                              }
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                                              }
                                            }
                                          },
                                          child: const Text("Resend", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],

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
                                _buildDisputeTile(complaints.length, () => _showComplaintsSheet(context, user.uid)),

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

  Widget _buildDisputeTile(int count, VoidCallback onTap) {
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
              children: const [
                Text(
                  "Disputes & Complaints",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                SizedBox(height: 3),
                Text(
                  "Customer claims & reports",
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
            InkWell(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: count > 0 ? Colors.orange.shade800 : primaryTeal,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  count > 0 ? "$count Filed" : "0 Active",
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showComplaintsSheet(BuildContext context, String providerId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Disputes & Complaints Against You',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Text(
                'Customer complaints forwarded to Admin for resolution',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const Divider(height: 20),
              Expanded(
                child: StreamBuilder<List<Complaint>>(
                  stream: FirestoreService().getProviderComplaints(providerId: providerId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                      return const Center(
                        child: Text(
                          'No complaints filed against your services.\nYour record is clean! 🎉',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }
                    return ListView.builder(
                      controller: scrollCtrl,
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final c = items[i];
                        final isResolved = c.status.toLowerCase() == 'resolved';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.subject,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isResolved ? Colors.green.shade50 : Colors.orange.shade50,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: isResolved ? Colors.green : Colors.orange,
                                        ),
                                      ),
                                      child: Text(
                                        c.status,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: isResolved ? Colors.green.shade800 : Colors.orange.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                if (c.serviceTitle != null && c.serviceTitle!.isNotEmpty)
                                  Text(
                                    'Service: ${c.serviceTitle}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                  ),
                                Text(
                                  c.reason,
                                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                                ),
                                if (c.adminResponse != null && c.adminResponse!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Admin Resolution: ${c.adminResponse}',
                                      style: TextStyle(fontSize: 11.5, color: Colors.blue.shade900),
                                    ),
                                  ),
                                ],
                              ],
                            ),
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
}

// ---------------------------------------------------------
// HOVER WRAPPER
// ---------------------------------------------------------
class _HoverWrapper extends StatefulWidget {
  final Widget Function(bool isHovered) builder;
  const _HoverWrapper({required this.builder});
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

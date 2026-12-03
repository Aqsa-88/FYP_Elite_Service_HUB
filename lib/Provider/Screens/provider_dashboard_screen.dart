import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import 'package:elite_services_hub/widgets/email_verification_banner.dart';
import 'package:elite_services_hub/widgets/app_help_center.dart';
import 'package:elite_services_hub/widgets/payout_request_sheet.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/models/complaint.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/utils/image_utils.dart';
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
  final FirestoreService _firestoreService = FirestoreService();
  String? _cachedUid;
  late Stream<List<ServiceModel>> _servicesStream;
  late Stream<List<Map<String, dynamic>>> _bookingsStream;
  late Stream<List<TransactionModel>> _transactionsStream;
  late Stream<List<Complaint>> _complaintsStream;

  void _ensureStreams(String uid) {
    if (_cachedUid == uid) return;
    _cachedUid = uid;
    _servicesStream = _firestoreService.getProviderServices(uid);
    _bookingsStream = _firestoreService.getProviderBookings();
    _transactionsStream = _firestoreService.getTransactions();
    _complaintsStream = _firestoreService.getProviderComplaints(providerId: uid);
  }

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
    _ensureStreams(user.uid);

    return StreamBuilder<List<ServiceModel>>(
      stream: _servicesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text(
                "Unable to load dashboard: ${snapshot.error}",
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final services = snapshot.data ?? [];
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _bookingsStream,
          builder: (context, bookingSnapshot) {
            final bookingCount = bookingSnapshot.data?.length ?? 0;

            return StreamBuilder<List<TransactionModel>>(
              stream: _transactionsStream,
              builder: (context, transactionSnapshot) {
                return StreamBuilder<List<Complaint>>(
                  stream: _complaintsStream,
                  builder: (context, complaintSnapshot) {
                    final hasSecondarySyncError = bookingSnapshot.hasError ||
                        transactionSnapshot.hasError ||
                        complaintSnapshot.hasError;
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
                            providerEarning: t.providerEarning,
                          )),
                      user.uid,
                    );
                    final reviewServices = services
                        .where((s) => s.approvedStatus != 'Approved' && s.approvedStatus != 'Active')
                        .take(2)
                        .toList();

                    // Calculate Counts
                    final pendingServicesCount = services.where((s) => s.approvedStatus == 'Pending').length;
                    final activeServicesCount = services
                        .where(
                          (s) =>
                              s.isActive &&
                              (s.approvedStatus == 'Approved' ||
                                  s.approvedStatus == 'Active'),
                        )
                        .length;

                    final fgColor = AppTheme.textColor(context);
                    final isDark = AppTheme.isDark(context);
                    return Scaffold(
                      backgroundColor: AppTheme.scaffoldColor(context),
                      appBar: AppBar(
                        automaticallyImplyLeading: false,
                        title: Text(
                          context.tx("Welcome"),
                          style: TextStyle(
                            color: fgColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                          ),
                        ),
                        backgroundColor: AppTheme.surfaceColor(context),
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        actions: [
                          IconButton(
                            tooltip: AppStrings.tr('Notifications'),
                            onPressed: () => _goTo('/notification'),
                            icon: Icon(Icons.notifications_none, color: fgColor),
                          ),
                          PopupMenuButton<String>(
                            tooltip: AppStrings.tr('More'),
                            icon: Icon(Icons.more_vert_rounded, color: fgColor),
                            onSelected: (value) {
                              if (value == 'lang') {
                                LocaleController.toggleLanguage();
                              } else if (value == 'theme') {
                                ThemeController.toggleTheme();
                              } else if (value == 'disputes') {
                                _showComplaintsSheet(context, user.uid);
                              } else if (value == 'help') {
                                AppHelpCenter.show(context, isProvider: true);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem<String>(
                                value: 'lang',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.translate_rounded, size: 20),
                                  title: Text(
                                    context.isUrdu ? 'English' : 'اردو (RTL)',
                                  ),
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'theme',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                    isDark
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                    size: 20,
                                  ),
                                  title: Text(
                                    AppStrings.tr(
                                      isDark
                                          ? 'Switch to Light Mode'
                                          : 'Switch to Dark Mode',
                                    ),
                                  ),
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'disputes',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.report_problem_outlined, size: 20),
                                  title: Text(AppStrings.tr('Disputes')),
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'help',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.help_outline_rounded, size: 20),
                                  title: Text(AppStrings.tr('Help & FAQ Center')),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      body: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const EmailVerificationBanner(),
                                if (hasSecondarySyncError)
                                  Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.orange.withValues(alpha: 0.45)),
                                    ),
                                    child: const Text(
                                      "Some live counts couldn't sync completely. Pull or navigate back to retry.",
                                      style: TextStyle(fontSize: 12, color: Colors.deepOrange),
                                    ),
                                  ),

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

                        const SizedBox(height: 18),
                        Text(
                          context.tx("Summary Cards"),
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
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
                              _buildSummaryCard("💰 Net Earnings (90%)", "PKR ${totalEarnings.toInt()}"),
                              _buildSummaryCard(
                                "🛠 Total Services",
                                "${services.length}",
                              ),
                            ],
                          ),
                        ),

                        // --- Earnings Analytics Overview Card (GAP 23) ---
                        _buildEarningsAnalyticsCard(
                          totalEarnings,
                          transactions,
                          user.uid,
                        ),
                        ProviderWalletPayoutCard(totalEarnings: totalEarnings),

                        const SizedBox(height: 25),
                        _buildSectionHeader("My Listing", '/details_services'),

                        if (isLoading)
                          const AppSkeletonList(count: 2, cardHeight: 92)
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
                              "Amount: ${AppValidators.formatPkr(t.amount)}",
                              t.status,
                              t.status == 'Completed' ? Colors.green : Colors.orange,
                              '/transaction_history',
                            ),
                          ),

                        const SizedBox(height: 85),
                      ],
                    ),
                  ),
                ),
              ),
              floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
              floatingActionButton: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AnimatedButton(
                    onPressed: () => _goTo('/add_services'),
                    text: "Add New Services",
                    color: primaryTeal,
                    height: 44,
                    fontSize: 14.5,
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
            context.tx(title),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          GestureDetector(
            onTap: () => _goTo(route),
            child: Text(
              context.tx("See All"),
              style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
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
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHovered ? primaryTeal : AppTheme.borderColor(context),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    AppValidators.formatPkr(s.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.w600, fontSize: 12),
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
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHovered
                ? primaryTeal.withOpacity(0.5)
                : AppTheme.borderColor(context),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppTheme.mutedTextColor(context)),
                  ),
                  Text(
                    "Status : $status",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _viewDetailsButton(route),
          ],
        ),
      ),
    );
  }

  Widget _viewDetailsButton(String route) {
    return InkWell(
      onTap: () => _goTo(route),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: primaryTeal,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          "View Details",
          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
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

  Widget _buildEarningsAnalyticsCard(
    double totalEarnings,
    List<TransactionModel> transactions,
    String uid,
  ) {
    double grossVolume = 0.0;
    double platformFee = 0.0;
    for (final t in transactions) {
      if (t.providerId != uid || t.status.trim().toLowerCase() != 'completed') {
        continue;
      }
      final titleLower = t.title.toLowerCase();
      if (titleLower.contains('ad boost') || titleLower.contains('boost')) {
        continue;
      }
      final g = t.grossAmount ?? AppValidators.parsePositivePrice(t.amount) ?? 0.0;
      grossVolume += g;
      final isTipTx =
          t.isTip ||
          (t.commissionRate != null && t.commissionRate == 0) ||
          titleLower.contains('tip');
      if (!isTipTx) {
        platformFee += t.platformFee ?? (g * 0.1);
      }
    }

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF042F2E),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF2DD4BF), size: 18),
                  const SizedBox(width: 8),
                  const Text(
                    "Earnings Analytics & Ledger",
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF14B8A6).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  "90% Share",
                  style: TextStyle(color: Color(0xFF2DD4BF), fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCountUpText(
            target: totalEarnings,
            prefix: 'PKR ',
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          const Text(
            "Net Take-Home Earnings (Transferred to Provider Wallet)",
            style: TextStyle(color: Color(0xFF99F6E4), fontSize: 11.5),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Row(
              children: [
                Expanded(
                  flex: 9,
                  child: Container(height: 6, color: const Color(0xFF14B8A6)),
                ),
                Expanded(
                  flex: 1,
                  child: Container(height: 6, color: const Color(0xFFF59E0B)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Gross Volume: PKR ${grossVolume.toStringAsFixed(0)}",
                style: const TextStyle(color: Color(0xFFCCFBF1), fontSize: 11),
              ),
              Text(
                "Admin Fee (10%): PKR ${platformFee.toStringAsFixed(0)}",
                style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value) {
    final parsedNum = AppValidators.parsePositivePrice(value);
    final isPkr = value.startsWith('PKR ');
    return AppScaleTap(
      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor(context)),
        ),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5),
            ),
            const SizedBox(height: 6),
            parsedNum != null
                ? AppCountUpText(
                    target: parsedNum,
                    prefix: isPkr ? 'PKR ' : '',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  )
                : Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
          ],
        ),
      ),
    );
  }

  // Helper method to build service image safely from base64 or URL
  Widget _buildServiceImage(ServiceModel service, double width, double height) {
    final source = (service.imageBase64 != null && service.imageBase64!.isNotEmpty)
        ? service.imageBase64
        : service.imageUrl;
    return ImageUtils.buildImage(
      source,
      width: width,
      height: height,
      fallback: Container(
        width: width,
        height: height,
        color: Colors.grey.shade200,
        child: const Icon(Icons.image),
      ),
    );
  }

  Widget _buildDisputeTile(int count, VoidCallback onTap) {
    return _HoverWrapper(
      builder: (isHovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHovered
                ? primaryTeal.withOpacity(0.5)
                : AppTheme.borderColor(context),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Disputes & Complaints",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  SizedBox(height: 3),
                  Text(
                    "Customer claims & reports",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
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
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Unable to load complaints: ${snapshot.error}',
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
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
                                  style: TextStyle(fontSize: 12, color: AppTheme.textColor(context)),
                                ),
                                if (c.adminResponse != null && c.adminResponse!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.successSurfaceColor(context),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Admin Resolution: ${c.adminResponse}',
                                      style: TextStyle(fontSize: 11.5, color: AppTheme.successTextColor(context)),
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

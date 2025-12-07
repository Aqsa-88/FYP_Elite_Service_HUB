// lib/dashboard_provider_screen.dart

import 'package:flutter/material.dart';
import 'Model/service_model.dart'; // Ensure this path is correct
import 'dart:io';

// -------------------------------------------------------------------------
// *** Solution 3B: Animated View Details Button ***
// -------------------------------------------------------------------------

class AnimatedViewDetailsButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Color primaryTeal;

  const AnimatedViewDetailsButton({
    Key? key,
    this.onPressed,
    required this.primaryTeal,
  }) : super(key: key);

  @override
  State<AnimatedViewDetailsButton> createState() =>
      _AnimatedViewDetailsButtonState();
}

class _AnimatedViewDetailsButtonState extends State<AnimatedViewDetailsButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    // GestureDetector handles press down/up events
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        if (widget.onPressed != null) {
          // Add a small delay for the visual effect to be visible
          Future.delayed(const Duration(milliseconds: 100), () {
            widget.onPressed!();
          });
        }
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          // Button Background Color (Green on Press, but text color logic is complex)
          color: _isPressed
              ? Colors.transparent
              : Colors.transparent, // Keeping transparent for minimal look
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          "View Details",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            // Text Color (Teal Green)
            color: widget.primaryTeal,
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------
// *** ProviderDashboardScreen State ***
// -------------------------------------------------------------------------

class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({Key? key}) : super(key: key);

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends State<ProviderDashboardScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int? _isCardTappedIndex;

  late AnimationController _animationController;
  late Animation<Color?> _colorAnimation;

  // --- Color Palette ---
  final Color primaryTeal = const Color(0xFF00A0A0);
  final Color lightBackground = const Color(0xFFFFFFFF);
  final Color animatedAccent = const Color(0xFFE0F7FA);
  final Color darkText = const Color(0xFF263238);
  final Color greyAccent = const Color(0xFF9E9E9E);
  final Color tapHighlightColor = const Color(0xFFB2EBF2);

  // --- Utility Widgets ---
  Widget _buildNavigationScreen(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: primaryTeal.withOpacity(0.5)),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(fontSize: 24, color: darkText)),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --- Missing Header Implementation ---
  Widget _buildSectionHeader(String title, {required bool showSeeAll}) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0, bottom: 5.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          if (showSeeAll)
            TextButton(
              onPressed: () {
                _showTopListingDetails("See All $title");
              },
              child: Text(
                "See All",
                style: TextStyle(
                  color: primaryTeal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- Missing Info Card Implementation ---
  Widget _buildInfoCard(
    String title,
    String count,
    bool hasDetails, {
    VoidCallback? onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: greyAccent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: primaryTeal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: darkText,
            ),
          ),
          if (hasDetails)
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                'Details >',
                style: TextStyle(color: primaryTeal, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  // --- Missing Summary Cards Row Implementation ---
  Widget _buildSummaryCardsRow() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.5,
      ),
      itemCount: summaryCards.length,
      itemBuilder: (context, index) {
        final item = summaryCards[index];
        return _buildInfoCard(
          item['title']!,
          item['count']!,
          false,
          onPressed: null,
        );
      },
    );
  }

  // --- Missing Empty State Card Implementation ---
  Widget _buildEmptyStateCard({
    required String message,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: greyAccent.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: primaryTeal.withOpacity(0.6)),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: greyAccent, fontSize: 16),
          ),
        ],
      ),
    );
  }

  // --- Missing Animated Card Implementations (Placeholder for brevity) ---
  Widget _buildSlidingAnimatedCard({
    required int index,
    required Widget child,
  }) {
    // Simple placeholder for the sliding animation
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: child);
  }

  Widget _buildAnimatedTapCard({
    required int index,
    required String title,
    required VoidCallback onTap,
    required Widget child,
  }) {
    // Simple placeholder for the tap animation
    return GestureDetector(onTap: onTap, child: child);
  }

  Widget _buildAnimatedListingCard(Service service) {
    // Simple placeholder for the listing animation
    return _buildListingCard(service);
  }
  // -------------------------------------------------------------------

  late final List<Widget> _widgetOptions = <Widget>[
    _buildMainDashboardContent(),
    _buildNavigationScreen("Messages Screen", Icons.mail_outline),
    _buildNavigationScreen("Notifications Screen", Icons.notifications_none),
    _buildNavigationScreen("Feedback Screen", Icons.favorite_border),
    _buildNavigationScreen("Profile Screen", Icons.person_outline),
  ];

  // Dummy data
  List<Service> myActiveListings = [
    // Add a default service for testing
    Service(
      title: "Wedding Planner Service",
      category: "Events",
      description: "Complete wedding planning services.",
      price: "150,000",
      priceType: "Event",
      location: "Islamabad",
      imagePath: null,
    ),
  ];

  final List<Map<String, dynamic>> summaryCards = [
    {"title": "Total Bookings", "count": "20"},
    {"title": "Total Earnings", "count": "PKR 120,508"},
    {"title": "Unique Customers", "count": "18"},
    {"title": "Total Services", "count": "24"},
  ];

  final List<Map<String, dynamic>> approveServices = [
    {
      "title": "Event Photographer",
      "subtitle": "Status: Pending Approval",
      "type": "Pending",
    },
    {
      "title": "Luxury Car Rental",
      "subtitle": "Status: Reject Approval",
      "type": "Reject",
    },
  ];

  final List<Map<String, dynamic>> transactionHistory = [
    {
      "title": "Luxury Car Rental",
      "subtitle": "Amount: PKR 7,500\nStatus: Completed",
    },
  ];

  // Dynamic list for top summary cards, updates based on 'myActiveListings' length
  List<Map<String, dynamic>> get summaryListingsDynamic {
    // *** Solution 1: My Listings count is calculated dynamically ***
    return [
      {
        "title": "My Listings",
        "count": myActiveListings.length.toString(),
        "hasDetails": true,
      },
      {"title": "Booking Details", "count": "3", "hasDetails": true},
      {
        "title": "Approve Services",
        "count": approveServices.length.toString(),
        "hasDetails": true,
      },
      {
        "title": "My Active Service",
        "count": myActiveListings.length.toString(),
        "hasDetails": true,
      },
      {"title": "Payment", "count": "5", "hasDetails": true},
    ];
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);

    _colorAnimation = ColorTween(
      begin: lightBackground,
      end: animatedAccent,
    ).animate(_animationController);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // --- Utility Functions ---

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // Function to navigate and add services
  void _navigateToAddServices() async {
    // Assumes '/add_services' returns a Service object upon successful addition
    final result = await Navigator.of(context).pushNamed('/add_services');

    if (result != null && result is Service) {
      setState(() {
        myActiveListings.insert(0, result); // Add to the list
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('New service "${result.title}" added to My Listing!'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // Displays a detailed dialog for a service listing
  void _showServiceDetails(Service service) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            ServiceDetailScreen(service: service, primaryTeal: primaryTeal),
      ),
    );
  }

  void _handleTopCardTap(int index, String title, VoidCallback? action) {
    setState(() {
      _isCardTappedIndex = index;
    });

    Future.delayed(const Duration(milliseconds: 400), () {
      if (action != null) {
        action();
      } else {
        _showTopListingDetails(title);
      }
      setState(() {
        _isCardTappedIndex = null;
      });
    });
  }

  void _showTopListingDetails(String title) {
    // In a real app, this would navigate to a full list screen
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Viewing Details for: $title')));
  }

  // --- Animation Widgets ---

  // *** Solution 3A: New Widget for Top-to-Bottom Slow Show Image Animation ***
  Widget _buildAnimatedImageAsset() {
    // Replace with a valid asset path and ensure it's in pubspec.yaml
    const String imageAssetPath = 'assets/dashboard_banner.png';

    // NOTE: This will use a placeholder Container if 'assets/dashboard_banner.png'
    // is not added correctly in pubspec.yaml and doesn't exist.

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 1200), // Slow duration
        curve: Curves.easeInOut,
        builder: (context, value, child) {
          return Opacity(
            opacity: value, // Fade-in effect
            child: Transform.translate(
              // Slide Down: Start from a negative Y offset and move to 0
              offset: Offset(0, (1 - value) * -100), // Start 100 pixels up
              child: child,
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.asset(
            imageAssetPath,
            height: 150,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 150,
                color: Colors.grey.shade300,
                child: Center(
                  child: Text(
                    "Dashboard Image Placeholder\n(Add $imageAssetPath to assets)",
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // --- Main Dashboard Content Widget (Modified) ---
  Widget _buildMainDashboardContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text(
            "Welcome",
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
          const SizedBox(height: 20),

          // *** Animated Image Asset ***
          _buildAnimatedImageAsset(),
          const SizedBox(height: 20),

          // Dynamic Info Cards...
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.2,
            ),
            itemCount: summaryListingsDynamic.length,
            itemBuilder: (context, index) {
              Map<String, dynamic> item = summaryListingsDynamic[index];
              return _buildSlidingAnimatedCard(
                index: index,
                child: _buildAnimatedTapCard(
                  index: index,
                  title: item['title']!,
                  onTap: () => _handleTopCardTap(
                    index,
                    item['title']!,
                    item['title'] == 'My Listings' ||
                            item['title'] == 'My Active Service'
                        ? () => _showTopListingDetails(item['title']!)
                        : null,
                  ),
                  child: _buildInfoCard(
                    item['title']!,
                    item['count']!,
                    item['hasDetails']!,
                    onPressed: null,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 25),

          _buildSectionHeader("Summary Cards", showSeeAll: false),
          const SizedBox(height: 10),
          _buildSummaryCardsRow(),
          const SizedBox(height: 25),

          _buildSectionHeader("My Listing", showSeeAll: true),
          const SizedBox(height: 10),

          // Show empty card if no listings
          if (myActiveListings.isEmpty)
            _buildEmptyStateCard(
              message:
                  "No active services yet. Add a new service to get started.",
              icon: Icons.add_business,
            )
          else
            // Listing cards with dedicated Fade/Slide animation
            ...myActiveListings.map(
              (service) => _buildAnimatedListingCard(service),
            ),
          const SizedBox(height: 20),

          _buildSectionHeader("Approve Services", showSeeAll: true),
          const SizedBox(height: 10),
          // Approve Services Cards with Slide-Up/Fade-in Animation
          ...approveServices.asMap().entries.map((entry) {
            int index = entry.key;
            Map<String, dynamic> item = entry.value;
            return _buildSlidingAnimatedCard(
              index: index,
              child: _buildApprovalListItem(
                item['title']!,
                item['subtitle']!,
                item['type']!,
              ),
            );
          }),
          const SizedBox(height: 20),

          _buildSectionHeader("Transaction History", showSeeAll: true),
          const SizedBox(height: 10),
          // Transaction History Cards with Slide-Up/Fade-in Animation
          ...transactionHistory.asMap().entries.map((entry) {
            int index = entry.key;
            Map<String, dynamic> item = entry.value;
            return _buildSlidingAnimatedCard(
              index: index,
              child: _buildTransactionCard(item['title']!, item['subtitle']!),
            );
          }),
          const SizedBox(height: 30),

          // Elevated Button to navigate and add new services
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _navigateToAddServices,
              icon: const Icon(Icons.add, size: 28),
              label: const Text(
                "Add New Services",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryTeal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 5,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --- Helper Widgets (Hover Effects) ---

  // *** Solution 4: Added StatefulBuilder and MouseRegion for Hover Effect ***
  Widget _buildListingCard(Service service) {
    return StatefulBuilder(
      builder: (context, setInternalState) {
        bool isHovered = false;

        return MouseRegion(
          onEnter: (event) => setInternalState(() => isHovered = true),
          onExit: (event) => setInternalState(() => isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            // Prominent Effect (Elevation/Shadow)
            decoration: BoxDecoration(
              color: isHovered
                  ? Colors.teal.shade50
                  : Colors.white, // Color Change on hover
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: isHovered
                      ? primaryTeal.withOpacity(0.3)
                      : Colors.grey.withOpacity(0.15),
                  blurRadius: isHovered ? 10 : 6,
                  offset: isHovered ? const Offset(0, 6) : const Offset(0, 4),
                ),
              ],
            ),
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  width: 50,
                  height: 50,
                  color: Colors.grey.shade200,
                  child:
                      (service.imagePath != null &&
                          service.imagePath!.isNotEmpty)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(
                            File(service.imagePath!),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.broken_image,
                              color: Colors.red.shade400,
                            ),
                          ),
                        )
                      : Icon(Icons.image, color: greyAccent),
                ),
              ),
              title: Text(
                service.title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: darkText,
                ),
              ),
              subtitle: Text(
                "${service.price}/${service.priceType}",
                style: TextStyle(color: greyAccent),
              ),
              // *** Solution 3B: Use the new Animated View Details Button ***
              trailing: AnimatedViewDetailsButton(
                onPressed: () => _showServiceDetails(service),
                primaryTeal: primaryTeal,
              ),
            ),
          ),
        );
      },
    );
  }

  // *** Solution 4: Added StatefulBuilder and MouseRegion for Hover Effect ***
  Widget _buildApprovalListItem(String title, String subtitle, String type) {
    Color statusColor;
    if (type == "Pending") {
      statusColor = Colors.orange.shade800;
    } else if (type == "Reject") {
      statusColor = Colors.red.shade700;
    } else {
      statusColor = Colors.green.shade600;
    }

    return StatefulBuilder(
      builder: (context, setInternalState) {
        bool isHovered = false;

        return MouseRegion(
          onEnter: (event) => setInternalState(() => isHovered = true),
          onExit: (event) => setInternalState(() => isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isHovered
                  ? Colors.teal.shade50
                  : Colors.white, // Color Change on hover
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isHovered ? primaryTeal : Colors.grey.shade300,
                width: isHovered ? 2 : 1,
              ), // Border on hover
              boxShadow: [
                BoxShadow(
                  color: isHovered
                      ? primaryTeal.withOpacity(0.3)
                      : Colors.grey.withOpacity(0.15),
                  blurRadius: isHovered ? 10 : 6,
                  offset: isHovered ? const Offset(0, 6) : const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: darkText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: statusColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // *** Solution 3B: Use the new Animated View Details Button ***
                AnimatedViewDetailsButton(
                  onPressed: () {},
                  primaryTeal: primaryTeal,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // *** Solution 4: Added StatefulBuilder and MouseRegion for Hover Effect ***
  Widget _buildTransactionCard(String title, String subtitle) {
    return StatefulBuilder(
      builder: (context, setInternalState) {
        bool isHovered = false;

        return MouseRegion(
          onEnter: (event) => setInternalState(() => isHovered = true),
          onExit: (event) => setInternalState(() => isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isHovered
                  ? Colors.teal.shade50
                  : Colors.white, // Color Change on hover
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: isHovered
                      ? primaryTeal.withOpacity(0.3)
                      : Colors.grey.withOpacity(0.15),
                  blurRadius: isHovered ? 10 : 6,
                  offset: isHovered ? const Offset(0, 6) : const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: darkText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 13, color: greyAccent),
                      ),
                    ],
                  ),
                ),
                // *** Solution 3B: Use the new Animated View Details Button ***
                AnimatedViewDetailsButton(
                  onPressed: () {},
                  primaryTeal: primaryTeal,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Main Build Method and Nav Bar ---

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: _colorAnimation.value,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: Padding(
              padding: const EdgeInsets.only(top: 10.0),
              child: Text(
                "Dashboard Provider",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkText,
                  fontSize: 24,
                ),
              ),
            ),
          ),
          body: IndexedStack(index: _selectedIndex, children: _widgetOptions),
          bottomNavigationBar: _buildCustomBottomNavBar(),
        );
      },
    );
  }

  Widget _buildCustomBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home_outlined, 0),
            _buildNavItem(Icons.mail_outline, 1),
            _buildNavItem(Icons.notifications_none, 2),
            _buildNavItem(Icons.favorite_border, 3),
            _buildNavItem(Icons.person_outline, 4, isProfile: true),
          ],
        ),
      ),
    );
  }

  // Individual item builder for the Bottom Navigation Bar
  Widget _buildNavItem(IconData icon, int index, {bool isProfile = false}) {
    final isSelected = _selectedIndex == index;

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Container(
        padding: const EdgeInsets.all(8.0),
        child: isProfile
            ? Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? primaryTeal : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: isSelected ? primaryTeal : greyAccent,
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              )
            : Icon(
                icon,
                color: isSelected ? primaryTeal : greyAccent,
                size: 28,
              ),
      ),
    );
  }
}

// -------------------------------------------------------------------------
// *** ServiceDetailScreen (Needed for Solution 1 Navigation) ***
// -------------------------------------------------------------------------

class ServiceDetailScreen extends StatelessWidget {
  final Service service;
  final Color primaryTeal;

  const ServiceDetailScreen({
    Key? key,
    required this.service,
    required this.primaryTeal,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          service.title,
          style: TextStyle(color: primaryTeal, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: primaryTeal),
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (service.imagePath != null && service.imagePath!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.file(
                  File(service.imagePath!),
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 200,
                    color: Colors.grey.shade300,
                    child: const Center(
                      child: Icon(
                        Icons.image_not_supported,
                        size: 50,
                        color: Colors.red,
                      ),
                    ),
                  ),
                ),
              ),
            if (service.imagePath == null || service.imagePath!.isEmpty)
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Icon(
                    Icons.business_center,
                    size: 50,
                    color: primaryTeal.withOpacity(0.5),
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Text(
              service.title,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: primaryTeal,
              ),
            ),
            const Divider(height: 30),
            _buildDetailRow(
              icon: Icons.category,
              label: 'Category',
              value: service.category,
              color: primaryTeal,
            ),
            _buildDetailRow(
              icon: Icons.location_on,
              label: 'Location',
              value: service.location,
              color: primaryTeal,
            ),
            _buildDetailRow(
              icon: Icons.monetization_on,
              label: 'Price',
              value: '${service.price} / ${service.priceType}',
              color: primaryTeal,
            ),
            const SizedBox(height: 20),
            Text(
              'Description:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: primaryTeal,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              service.description,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

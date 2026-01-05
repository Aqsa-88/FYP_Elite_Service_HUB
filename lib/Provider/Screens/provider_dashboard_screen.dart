import 'package:flutter/material.dart';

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
  final Color primaryTeal = const Color(0xFF1E5F5D);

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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          "Welcome",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 24,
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
      body: Stack(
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
                  globalListings.length,
                  '/details_services',
                ),
                _buildCompactStatTile(
                  "Booking Details",
                  5,
                  '/booking_details_service',
                ),
                _buildCompactStatTile(
                  "Approve Services",
                  2,
                  '/approve_services',
                ),
                _buildCompactStatTile(
                  "My Active Service",
                  5,
                  '/my_active_service',
                ),
                _buildCompactStatTile("Payments", 5, '/transaction_history'),

                const SizedBox(height: 20),
                const Text(
                  "Summary Cards",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // Horizontal Summary
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildSummaryCard("👥 Unique Customers", "18"),
                      _buildSummaryCard("📦 Total Bookings", "25"),
                      _buildSummaryCard("💰 Total Earnings", "PKR 120,000"),
                      _buildSummaryCard(
                        "🛠 Total Services",
                        "${globalListings.length}",
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),
                _buildSectionHeader("My Listing", '/details_services'),

                // DYNAMIC LISTING: Ab ye globalListings se data uthayega
                ...globalListings.map(
                  (s) => _buildAnimatedImageCard(s, '/details_services'),
                ),

                const SizedBox(height: 15),
                _buildSectionHeader("Approve Services", '/approve_services'),
                _buildAnimatedStatusCard(
                  "Event Photographer",
                  "Photography",
                  "Pending Approval",
                  Colors.orange,
                  '/approve_services',
                ),
                _buildAnimatedStatusCard(
                  "Luxury Car Rental",
                  "Car Rental",
                  "Reject Approval",
                  Colors.red,
                  '/approve_services',
                ),

                const SizedBox(height: 15),
                _buildSectionHeader(
                  "Transaction History",
                  '/transaction_history',
                ),
                _buildAnimatedStatusCard(
                  "Luxury Car Rental",
                  "Amount : PKR 75000",
                  "Completed",
                  Colors.green,
                  '/transaction_history',
                ),

                const SizedBox(height: 110),
              ],
            ),
          ),

          // Add Button
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: _HoverWrapper(
              builder: (isHovered) => AnimatedScale(
                scale: isHovered ? 1.02 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: ElevatedButton.icon(
                  onPressed: () => _goTo('/add_services'),
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text(
                    "Add New Services",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryTeal,
                    minimumSize: const Size(double.infinity, 55),
                    elevation: isHovered ? 12 : 5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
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

  Widget _buildAnimatedImageCard(Service s, String route) {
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
              child: Image.network(
                s.imageUrl,
                width: 80,
                height: 60,
                fit: BoxFit.cover,
                // Slow Loading Animation
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(seconds: 1),
                    curve: Curves.easeOut,
                    child: child,
                  );
                },
              ),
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
                    s.formattedPrice,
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

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      selectedItemColor: primaryTeal,
      unselectedItemColor: Colors.grey,
      showSelectedLabels: false,
      onTap: (index) {
        if (index == 1) _goTo('/message');
        if (index == 2) _goTo('/notification');
        if (index == 3) _goTo('/feedback');
        if (index == 4) _goTo('/profile');
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: ""),
        BottomNavigationBarItem(icon: Icon(Icons.mail_outline), label: ""),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications_none),
          label: "",
        ),
        BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: ""),
        BottomNavigationBarItem(
          icon: CircleAvatar(
            radius: 12,
            child: Icon(Icons.person_2_outlined, size: 16),
          ),
          label: "",
        ),
      ],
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

// import 'package:flutter/material.dart';
// // import 'Model/service_model.dart'; // اگر Service ماڈل الگ فائل میں ہے تو اس کو un-comment کریں۔
//
// import 'custom_nav_bar.dart';
// import 'add_services_screen.dart';
//
// // =========================================================================
// //                           SERVICE MODEL
// // =========================================================================
//
// class Service {
//   final String category;
//   final String title;
//   final String price;
//   final String priceType;
//   final String location;
//   final String description;
//   final String? imagePath;
//   final String? account;
//   final String? date;
//   // Local path or Placeholder ID
//
//   Service({
//     required this.category,
//     required this.title,
//     required this.price,
//     required this.priceType,
//     required this.location,
//     required this.description,
//     this.imagePath,
//     this.account,
//     this.date,
//   });
//
//   // Helper method to display price format
//   String get formattedPrice => 'PKR $price / $priceType';
// }
//
//
// // =========================================================================
// //                         DASHBOARD SCREEN
// // =========================================================================
// class ProviderDashboardScreen extends StatefulWidget {
//   const ProviderDashboardScreen({super.key});
//
//   @override
//   State<ProviderDashboardScreen> createState() => _ProviderDashboardScreenState();
// }
//
// class _ProviderDashboardScreenState extends State<ProviderDashboardScreen> {
//   int _selectedIndex = 0;
//
//   // 🌟 ڈائنامک ڈیٹا کے لیے ویری ایبلز 🌟
//   // 1. My Listings کی اصل لسٹ
//   List<Service> _myListings = [
//     Service(
//       category: 'Photography',
//       title: 'Event Photographer',
//       price: '15000',
//       priceType: 'Event',
//       location: 'Lahore',
//       description: 'Professional event photography service.',
//       imagePath: 'assets/images/photographer_placeholder.jpg',
//     ),
//     Service(
//       category: 'Trip',
//       title: 'Lahore to Multan',
//       price: '15000',
//       priceType: 'ticket',
//       location: 'Lahore',
//       description: 'Air travel service for intercity trip.',
//     ),
//   ];
//
//   // 2. باقی ڈائنامک کاؤنٹس (یہاں آپ ڈیٹا بیس سے اصل ویلیوز لوڈ کریں گے)
//   int _totalBookings = 25;
//   double _totalEarnings = 120000;
//   int _pendingApprovalsCount = 5;
//   int _activeServicesCount = 5;
//   int _pendingPaymentsCount = 5;
//
//   // ==========================================
//   // Custom Bottom Bar کے لیے یہ فنکشن ضروری ہے
//   // ==========================================
//   void _onItemTapped(int index) {
//     setState(() {
//       _selectedIndex = index;
//     });
//   }
//
//   void _navigateToAddService() async {
//     final result = await Navigator.push(
//       context,
//       MaterialPageRoute(builder: (context) => const AddServicesScreen()),
//     );
//
//     if (result != null && result is Service) {
//       setState(() {
//         // نئی سروس کو لسٹ میں شامل کریں
//         _myListings.add(result);
//
//         // اگر آپ چاہیں تو Total Services کاؤنٹ کو بھی یہاں بڑھا سکتے ہیں،
//         // لیکن ہم اسے get myListingCount() کے ذریعے ڈائنامک رکھیں گے۔
//
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('${result.title} added!')),
//         );
//       });
//     }
//   }
//
//   // 🌟 Helper Getter: My Listing Count کو ڈائنامک کرنے کے لیے
//   int get myListingCount => _myListings.length;
//
//   // --- Helper Widget: Build List Tile ---
//   Widget _buildListTile({required String title}) {
//     // 🌟 ڈائنامک کاؤنٹ کیلکولیٹ کریں 🌟
//     int displayCount;
//     switch (title) {
//       case 'My Listings':
//         displayCount = myListingCount;
//         break;
//       case 'Booking Details':
//         displayCount = _totalBookings; // Dummy/Database Value
//         break;
//       case 'Approve Services':
//         displayCount = _pendingApprovalsCount; // Dummy/Database Value
//         break;
//       case 'My Active Service':
//         displayCount = _activeServicesCount; // Dummy/Database Value
//         break;
//       case 'Payment':
//         displayCount = _pendingPaymentsCount; // Dummy/Database Value
//         break;
//       default:
//         displayCount = 0;
//     }
//
//
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             title,
//             style: const TextStyle(fontSize: 16),
//           ),
//           TextButton(
//             onPressed: () { /* view Details action */ },
//             style: TextButton.styleFrom(
//               backgroundColor: const Color(0xFF00675B), // Green Background
//               padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//               minimumSize: Size.zero,
//               tapTargetSize: MaterialTapTargetSize.shrinkWrap,
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
//             ),
//             child: Row(
//               children: [
//                 Text(
//                   '$displayCount', // 🌟 یہاں ڈائنامک کاؤنٹ دکھائیں 🌟
//                   style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
//                 ),
//                 const SizedBox(width: 4),
//                 const Text('view Details', style: TextStyle(color: Colors.white, fontSize: 12)),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // --- Helper Widget: Build Summary Card ---
//   Widget _buildSummaryCard({
//     required IconData icon,
//     required String title,
//     required String value,
//     bool isCurrency = false,
//   }) {
//     // 🌟 Total Services کاؤنٹ کو ڈائنامک کریں 🌟
//     String displayValue;
//     if (title == 'Total Services') {
//       displayValue = '$myListingCount';
//     } else if (title == 'Total Earnings') {
//       // Earnings کو format کریں
//       displayValue = 'PKR ${_totalEarnings.toStringAsFixed(0)}';
//     } else if (title == 'Total Bookings') {
//       displayValue = '$_totalBookings';
//     }
//     else {
//       displayValue = value;
//     }
//
//     Color iconColor = title == 'Total Services' ? Colors.brown.shade400 : Colors.teal;
//
//     return Expanded(
//       child: Card(
//         elevation: 0,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(10),
//           side: BorderSide(color: Colors.grey.shade200),
//         ),
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.start,
//                 children: [
//                   Icon(icon, size: 16, color: iconColor),
//                   const SizedBox(width: 4),
//                   Expanded(
//                     child: Text(
//                       displayValue,
//                       style: TextStyle(
//                         fontSize: isCurrency ? 14 : 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 5),
//               Text(
//                 title,
//                 style: const TextStyle(fontSize: 12, color: Colors.grey),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // --- Helper Widget: Build Heading With See All ---
//   Widget _buildHeadingWithSeeAll({required String title}) {
//     // ... (same as before)
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           title,
//           style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//         ),
//         TextButton(
//           onPressed: () { /* See All action */ },
//           style: TextButton.styleFrom(
//             padding: EdgeInsets.zero,
//             minimumSize: const Size(50, 20),
//             tapTargetSize: MaterialTapTargetSize.shrinkWrap,
//           ),
//           child: const Text('See All', style: TextStyle(color: Colors.grey)),
//         ),
//       ],
//     );
//   }
//
//   // --- Helper Widget: Build Active Listing Card ---
//   Widget _buildActiveListingCard(Service service) {
//     // ... (same as before)
//     bool showImagePlaceholder = service.imagePath != null && service.imagePath!.isNotEmpty;
//
//     return Card(
//       margin: const EdgeInsets.only(bottom: 10),
//       elevation: 0.5,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//       child: InkWell(
//         onTap: () { /* Action for listing click */ },
//         child: Padding(
//           padding: const EdgeInsets.all(12.0),
//           child: Row(
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               if (showImagePlaceholder)
//                 ClipRRect(
//                   borderRadius: BorderRadius.circular(8.0),
//                   child: Container(
//                     width: 70,
//                     height: 70,
//                     color: Colors.grey.shade300,
//                     child: const Center(child: Icon(Icons.photo_camera, color: Colors.white)),
//                   ),
//                 ),
//               if (showImagePlaceholder) const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Text(
//                       service.title,
//                       style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       service.formattedPrice,
//                       style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.w500),
//                     ),
//                   ],
//                 ),
//               ),
//               TextButton(
//                 onPressed: () {},
//                 style: TextButton.styleFrom(
//                   backgroundColor: const Color(0xFF00675B), // Green background
//                   padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                   minimumSize: Size.zero,
//                   tapTargetSize: MaterialTapTargetSize.shrinkWrap,
//                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
//                 ),
//                 child: const Text('view Details', style: TextStyle(color: Colors.white, fontSize: 12)),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // --- Helper Widget: Approve/Transaction Card (Re-implemented based on new screenshots) ---
//   Widget _buildStatusCard({
//     required String title,
//     required String subtitle1,
//     required String subtitle2,
//     required Color statusColor,
//   }) {
//     // ... (same as before)
//     return Card(
//       margin: const EdgeInsets.only(bottom: 10),
//       elevation: 0.5,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//       child: Padding(
//         padding: const EdgeInsets.all(12.0),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     title,
//                     style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     subtitle1,
//                     style: const TextStyle(color: Colors.grey, fontSize: 13),
//                   ),
//                   Text(
//                     subtitle2,
//                     style: TextStyle(color: statusColor, fontWeight: FontWeight.w500, fontSize: 13),
//                   ),
//                 ],
//               ),
//             ),
//             TextButton(
//               onPressed: () {},
//               style: TextButton.styleFrom(
//                 backgroundColor: const Color(0xFF00675B),
//                 padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                 minimumSize: Size.zero,
//                 tapTargetSize: MaterialTapTargetSize.shrinkWrap,
//                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
//               ),
//               child: const Text('view Details', style: TextStyle(color: Colors.white, fontSize: 12)),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//
//   // --- Main Build Method ---
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         // Clock and iOS style indicators placeholder
//         title: const Text('9:41', style: TextStyle(color: Colors.black, fontSize: 16)),
//         centerTitle: false,
//         backgroundColor: Colors.white,
//         elevation: 0,
//         actions: [
//           // Placeholder for battery/wifi icons
//         ],
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.symmetric(horizontal: 16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Text('Welcome', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
//             const SizedBox(height: 20),
//
//             // --- Menu/Count Listings (Now dynamic using _myListings.length) ---
//             _buildListTile(title: 'My Listings'),
//             _buildListTile(title: 'Booking Details'),
//             _buildListTile(title: 'Approve Services'),
//             _buildListTile(title: 'My Active Service'),
//             _buildListTile(title: 'Payment'),
//
//             const SizedBox(height: 30),
//
//             // --- Summary Cards Section (Now dynamic) ---
//             const Text('Summary Cards', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
//             const SizedBox(height: 10),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 _buildSummaryCard(icon: Icons.bookmark_border, title: 'Total Bookings', value: '$_totalBookings'),
//                 _buildSummaryCard(icon: Icons.attach_money, title: 'Total Earnings', value: 'PKR ${_totalEarnings.toStringAsFixed(0)}', isCurrency: true),
//                 _buildSummaryCard(icon: Icons.all_inbox, title: 'Total Services', value: '$myListingCount'),
//               ],
//             ),
//
//             // Image indicators placeholder for Summary Cards
//             const Padding(
//               padding: EdgeInsets.only(top: 8.0, bottom: 20),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(Icons.circle, size: 6, color: Colors.grey),
//                   SizedBox(width: 4),
//                   Icon(Icons.circle, size: 6, color: Colors.grey),
//                   SizedBox(width: 4),
//                   Icon(Icons.circle, size: 6, color: Colors.grey),
//                 ],
//               ),
//             ),
//
//
//             // --- My Listing Section (Show only if listings exist) ---
//             _buildHeadingWithSeeAll(title: 'My Listing'),
//             const SizedBox(height: 10),
//             // 🌟 صرف تبھی لسٹ دکھائیں جب لسٹنگز موجود ہوں 🌟
//             if (_myListings.isEmpty)
//               const Center(
//                 child: Padding(
//                   padding: EdgeInsets.symmetric(vertical: 40.0),
//                   child: Text(
//                     'No Services Added Yet. Click "Add New Services" to start.',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(color: Colors.grey),
//                   ),
//                 ),
//               )
//             else
//             // Dynamic Listings
//               ..._myListings.map((listing) => _buildActiveListingCard(listing)).toList(),
//
//
//             const SizedBox(height: 30),
//
//             // --- Approve Services Section ---
//             _buildHeadingWithSeeAll(title: 'Approve Services'),
//             const SizedBox(height: 10),
//             _buildStatusCard(
//               title: 'Event Photographer',
//               subtitle1: 'Category : Photography',
//               subtitle2: 'Status : Pending Approval',
//               statusColor: Colors.orange.shade700,
//             ),
//             _buildStatusCard(
//               title: 'Luxury Car Rental',
//               subtitle1: 'Category : Car Rental',
//               subtitle2: 'Status : Reject Approval',
//               statusColor: Colors.red,
//             ),
//
//
//             const SizedBox(height: 30),
//
//             // --- Transaction History Section ---
//             _buildHeadingWithSeeAll(title: 'Transaction History'),
//             const SizedBox(height: 10),
//             _buildStatusCard(
//               title: 'Luxury Car Rental',
//               subtitle1: 'Amount : PKR 75000',
//               subtitle2: 'Status : Completed',
//               statusColor: Colors.green.shade700,
//             ),
//
//
//             const SizedBox(height: 30),
//
//             // --- Add New Services Button ---
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton.icon(
//                 onPressed: _navigateToAddService,
//                 icon: const Icon(Icons.add, color: Colors.white),
//                 label: const Text(
//                   'Add New Services',
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
//                 ),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: const Color(0xFF00675B),
//                   padding: const EdgeInsets.symmetric(vertical: 15),
//                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//                   elevation: 0,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 20),
//           ],
//         ),
//       ),
//
//       // 💥 کسٹم باٹم نیویگیشن بار 💥
//       bottomNavigationBar: CustomNavBar(
//         selectedIndex: _selectedIndex,
//         onItemTapped: _onItemTapped,
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';

// --------------------------
// Service model (local)
// --------------------------
class Service {
  final String id;
  final String category;
  final String title;
  final String price; // store numeric as string for demo; you can change to double
  final String priceType;
  final String location;
  final String description;
  final String? imagePath;
  final DateTime createdAt;

  Service({
    required this.id,
    required this.category,
    required this.title,
    required this.price,
    required this.priceType,
    required this.location,
    required this.description,
    this.imagePath,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get formattedPrice => 'PKR $price / $priceType';
}

// --------------------------
// Provider Dashboard Screen
// --------------------------
class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends State<ProviderDashboardScreen> {
  int _selectedIndex = 0;

  // Demo dynamic lists (replace these with real data from Firestore or API)
  final List<Service> _myListings = [
    // start with two items to match screenshot feel — remove if you want empty default
    Service(
      id: 's1',
      category: 'Photography',
      title: 'Event Photographer',
      price: '15000',
      priceType: 'Event',
      location: 'Lahore',
      description: 'Professional event photography service.',
      imagePath: null,
    ),
    Service(
      id: 's2',
      category: 'Travel',
      title: 'Lahore to Multan',
      price: '15000',
      priceType: 'Ticket',
      location: 'Lahore',
      description: 'Air travel service for intercity trip.',
      imagePath: null,
    ),
  ];

  // Approvals list (pending/approved/rejected)
  final List<Map<String, dynamic>> _approveServices = [
    {
      'id': 'a1',
      'title': 'Event Photographer',
      'category': 'Photography',
      'status': 'Pending'
    },
    {
      'id': 'a2',
      'title': 'Luxury Car Rental',
      'category': 'Car Rental',
      'status': 'Rejected'
    },
  ];

  // Transactions (history)
  final List<Map<String, dynamic>> _transactions = [
    {
      'id': 't1',
      'title': 'Luxury Car Rental',
      'amount': '75000',
      'status': 'Completed'
    },
  ];

  // Bookings count (you might store detailed bookings list in real app)
  int _totalBookings = 25; // will be dynamic in real app

  double get _totalEarnings {
    // compute from transactions for demo
    double total = 0;
    for (var t in _transactions) {
      total += double.tryParse(t['amount'].toString()) ?? 0;
    }
    return total;
  }

  int get _totalServices => _myListings.length;
  int get _pendingApprovals =>
      _approveServices.where((e) => e['status'] == 'Pending').length;
  int get _activeServicesCount => _myListings.length; // example mapping

  // -------------------------------------
  // Navigation & Mutators
  // -------------------------------------
  void _onItemTapped(int index) {
    // bottom nav action — we only update selected index for UI highlight
    setState(() {
      _selectedIndex = index;
    });

    // Navigate to corresponding route (replace with exact routes in main.dart)
    switch (index) {
      case 0:
      // Home (stay)
        break;
      case 1:
        Navigator.pushReplacementNamed(context, '/MessageListScreen');
        break;
      case 2:
        Navigator.pushReplacementNamed(context, '/notification');
        break;
      case 3:
        Navigator.pushReplacementNamed(context, '/Feedback');
        break;
      case 4:
        Navigator.pushReplacementNamed(context, '/profile');
        break;
    }
  }

  // Navigate to add service screen and accept return value
  Future<void> _navigateToAddService() async {
    // We use named route '/add_services' — your AddServicesScreen should push a Service or Map on pop
    final result = await Navigator.pushNamed(context, '/add_services');

    if (result != null) {
      // Accept Service instance or Map
      if (result is Service) {
        setState(() {
          _myListings.add(result);
        });
        _showSnack('${result.title} added');
      } else if (result is Map<String, dynamic>) {
        // adapt if your add screen returns map
        final s = Service(
          id: result['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
          category: result['category'] ?? 'Unknown',
          title: result['title'] ?? 'Untitled',
          price: result['price']?.toString() ?? '0',
          priceType: result['priceType'] ?? 'Unit',
          location: result['location'] ?? '',
          description: result['description'] ?? '',
          imagePath: result['imagePath'],
        );
        setState(() {
          _myListings.add(s);
        });
        _showSnack('${s.title} added');
      } else {
        // unknown return — ignore
      }
    }
  }

  // Helper for small Snackbar
  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  // -------------------------------------
  // UI Helpers
  // -------------------------------------
  Widget _buildListTile({required String title, required int count, required VoidCallback onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 16)),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6F6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text('$count', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFF00675B),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('View Details', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({required IconData icon, required String title, required String value}) {
    return Expanded(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, size: 18, color: Colors.teal),
                const SizedBox(width: 8),
                Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))),
              ]),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListingCard(Service s) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0.8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: s.imagePath != null
              ? Image.asset(s.imagePath!, width: 70, height: 70, fit: BoxFit.cover)
              : Container(
            width: 70,
            height: 70,
            color: Colors.grey.shade200,
            child: const Icon(Icons.photo_camera, color: Colors.grey, size: 28),
          ),
        ),
        title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(s.formattedPrice),
        trailing: ElevatedButton(
          onPressed: () {
            // view details or open service details page
            Navigator.pushNamed(context, '/DetailScreen', arguments: s);
          },
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: const Text('View Details'),
        ),
      ),
    );
  }

  Widget _buildApprovalCard(Map<String, dynamic> a) {
    final status = a['status']?.toString() ?? 'Pending';
    final color = status == 'Pending' ? Colors.orange : (status == 'Rejected' ? Colors.red : Colors.green);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0.6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a['title'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Category: ${a['category'] ?? 'Unknown'}', style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 6),
                Text('Status: $status', style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              ]),
            ),
            ElevatedButton(
              onPressed: () {
                // open approval details screen or action
                Navigator.pushNamed(context, '/approve_services');
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('View Details'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> t) {
    final status = t['status'] ?? 'Pending';
    final color = (status == 'Completed') ? Colors.green : Colors.orange;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0.6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        title: Text(t['title'] ?? 'Untitled', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Amount: PKR ${t['amount']}'),
        trailing: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        onTap: () => Navigator.pushNamed(context, '/transaction_history'),
      ),
    );
  }

  // -------------------------------------
  // Build
  // -------------------------------------
  @override
  Widget build(BuildContext context) {
    // Screen padding similar to screenshot
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Welcome', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.add_alert_outlined, color: Colors.grey)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Top small tiles (My Listings, Booking Details, Approve Services, My Active Service, Payment)
          _buildListTile(
            title: 'My Listings',
            count: _totalServices,
            onSeeAll: () => Navigator.pushNamed(context, '/ActiveBooking'),
          ),
          _buildListTile(
            title: 'Booking Details',
            count: _totalBookings,
            onSeeAll: () => Navigator.pushNamed(context, '/ActiveBooking'),
          ),
          _buildListTile(
            title: 'Approve Services',
            count: _pendingApprovals,
            onSeeAll: () => Navigator.pushNamed(context, '/approve_services'),
          ),
          _buildListTile(
            title: 'My Active Service',
            count: _activeServicesCount,
            onSeeAll: () => Navigator.pushNamed(context, '/ActiveBooking'),
          ),
          _buildListTile(
            title: 'Payment',
            count: _transactions.length,
            onSeeAll: () => Navigator.pushNamed(context, '/transaction_history'),
          ),

          const SizedBox(height: 18),

          // Summary Cards
          const Text('Summary Cards', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(children: [
            _buildSummaryCard(icon: Icons.bookmark_border, title: 'Total Bookings', value: '$_totalBookings'),
            const SizedBox(width: 8),
            _buildSummaryCard(icon: Icons.attach_money, title: 'Total Earnings', value: 'PKR ${_totalEarnings.toStringAsFixed(0)}'),
            const SizedBox(width: 8),
            _buildSummaryCard(icon: Icons.all_inbox, title: 'Total Services', value: '$_totalServices'),
          ]),

          const SizedBox(height: 18),

          // My Listing
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('My Listing', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/ActiveBooking'),
              child: const Text('See All', style: TextStyle(color: Colors.grey)),
            ),
          ]),
          const SizedBox(height: 8),

          if (_myListings.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(children: [
                  const Text('No Services Added Yet', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: _navigateToAddService, child: const Text('Add New Service')),
                ]),
              ),
            )
          else
            Column(children: _myListings.map(_buildListingCard).toList()),

          const SizedBox(height: 16),

          // Approve Services
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Approve Services', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/approve_services'),
              child: const Text('See All', style: TextStyle(color: Colors.grey)),
            ),
          ]),
          const SizedBox(height: 8),
          Column(children: _approveServices.map(_buildApprovalCard).toList()),

          const SizedBox(height: 16),

          // Transaction History
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Transaction History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/transaction_history'),
              child: const Text('See All', style: TextStyle(color: Colors.grey)),
            ),
          ]),
          const SizedBox(height: 8),
          Column(children: _transactions.map(_buildTransactionCard).toList()),

          const SizedBox(height: 20),

          // Add New Services Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _navigateToAddService,
              icon: const Icon(Icons.add),
              label: const Text('Add New Services', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00675B),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),

          const SizedBox(height: 40), // spacing for bottom nav
        ]),
      ),

      // Custom modern bottom nav (Option C)
      bottomNavigationBar: _ModernBottomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}

// ---------------------------------
// Modern Bottom NavBar (in-file)
// ---------------------------------
class _ModernBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;

  const _ModernBottomNavBar({
    required this.selectedIndex,
    required this.onItemTapped,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': Icons.home, 'label': 'Home', 'route': '/Customerdashboard'},
      {'icon': Icons.mail_outline, 'label': 'Inbox', 'route': '/MessageListScreen'},
      {'icon': Icons.notifications_none, 'label': 'Alerts', 'route': '/notification'},
      {'icon': Icons.favorite_border, 'label': 'Favorites', 'route': '/Feedback'},
      {'icon': Icons.person_outline, 'label': 'Profile', 'route': '/profile'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 10)],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isSelected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onItemTapped(index),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF00675B) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected ? null : Border.all(color: Colors.transparent),
                  ),
                  child: Icon(item['icon'] as IconData, color: isSelected ? Colors.white : Colors.grey.shade700),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 60,
                  child: Text(item['label'] as String,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: isSelected ? const Color(0xFF00675B) : Colors.grey.shade600)),
                )
              ],
            ),
          );
        }),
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
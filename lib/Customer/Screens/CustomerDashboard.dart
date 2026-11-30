import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Added for Timestamp
import '../../models/service_model.dart';
import '../../models/transaction_model.dart'; // Added for TransactionModel
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'user_custom_nav_bar.dart';
import 'ServicesListingScreen.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key}); // Added Key and super call


  @override
  State<CustomerDashboard> createState() => _CustomerDashboard();
}

class _CustomerDashboard extends State<CustomerDashboard> {
  int _selectedIndex = 0;

 void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }
  final PageController _controller = PageController();
  final List<String> banners = [
    'assets/images/bannerimg.png',
    'assets/images/bannerair.png',
    'assets/images/bannercar.png',
    'assets/images/bannerpic.png',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Welcome",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.black,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            if (currentUser != null && !currentUser.emailVerified) ...[
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                            "Please verify your email address to secure your account recovery.",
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
              const SizedBox(height: 6),
            ],

            // 1. Horizontal Scrollable Banners (PageView)
            SizedBox(
              height: 160,
              child: PageView.builder(
                controller: _controller,
                itemCount: banners.length,
                itemBuilder: (context, index) {
                  const bannerCategories = [
                    'Real Estate',
                    'Flight Booking',
                    'Car Rental',
                    'Tour Packages',
                  ];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ServicesListingScreen(
                            initialCategory: bannerCategories[index],
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.asset(
                          banners[index],
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: SmoothPageIndicator(
                controller: _controller,
                count: banners.length,
                effect: WormEffect(
                  dotHeight: 10,
                  dotWidth: 10,
                  activeDotColor: Colors.blue,
                  dotColor: Colors.grey.shade300,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 2. Category Grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.5,
                ),
                itemCount: 8,
                itemBuilder: (context, index) {
                  final titles = [
                    'Real Estate',
                    'Car Rental',
                    'House Rental',
                    'Photography',
                    'Cafe & Restaurants',
                    'Flight Booking',
                    'Visa Services',
                    'Tour Packages',
                  ];

                  final imagePaths = [
                    'assets/images/booking1.png',
                    'assets/images/booking2.png',
                    'assets/images/booking3.png',
                    'assets/images/booking4.png',
                    'assets/images/booking5.png',
                    'assets/images/booking6.png',
                    'assets/images/aroplan.jpeg',
                    'assets/images/bannerpic.png',
                  ];

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ServicesListingScreen(
                            initialCategory: titles[index],
                          ),
                        ),
                      );
                    },
                    child: CategoryGridItem(
                      title: titles[index],
                      imageUrl: imagePaths[index],
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 30),

            // 3. "Book Your Next Trip in 3 Easy Steps" Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Book Your Next Trip\nIn 3 Easy Steps',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 15),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  StepItem(
                    image: 'assets/images/tripstep3.png',
                    title: 'Choose Service',
                    description:
                        'Browse verified categories and pick the service that fits your needs.',
                  ),
                  const SizedBox(height: 10),
                  StepItem(
                    image: 'assets/images/tripstep2.png',
                    title: 'Make Payment',
                    description:
                        'Confirm your booking and complete payment safely in a few taps.',
                  ),
                  const SizedBox(height: 10),
                  StepItem(
                    image: 'assets/images/tripstep1.png',
                    title: 'Get Service On Schedule',
                    description:
                        'Coordinate directly with your provider and enjoy timely delivery.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // 4. Bottom Grid (Icons with titles and descriptions)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.85,
                ),
                itemCount: 4,
                itemBuilder: (context, index) {
                  final titles = [
                    'Best Flights',
                    'Calculated Weather',
                    'Local Events',
                    'Customization',
                  ];

                  final descriptions = [
                    'Find cheap and fast flight deals easily.',
                    'Get real-time weather updates for planning.',
                    'Discover exciting local events around you.',
                    'Personalize your travel experience.',
                  ];

                  final iconAssets = [
                    'assets/images/Group1.png',
                    'assets/images/Group2.png',
                    'assets/images/Group3.png',
                    'assets/images/Group4.png',
                  ];

                  final targetCategories = [
                    'Flight Booking',
                    'Tour Packages',
                    'Photography',
                    'All',
                  ];

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ServicesListingScreen(
                            initialCategory: targetCategories[index],
                          ),
                        ),
                      );
                    },
                    child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      // Added border to make it visible on white background
                      border: Border.all(
                        color: Colors.black.withOpacity(0.2),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          iconAssets[index],
                          height: 60,
                          width: 60,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          titles[index],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          descriptions[index],
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            // 5. Airline/Travel Partner Logos
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                        child: Center(
                          child: Image.asset(
                            'assets/images/imageDown1.png',
                            height: 60,
                            width: 60,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Image.asset(
                            'assets/images/imageDown2.png',
                            height: 60,
                            width: 60,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Image.asset(
                            'assets/images/imageDown3.png',
                            height: 60,
                            width: 60,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Image.asset(
                            'assets/images/imageDown4.png',
                            height: 60,
                            width: 60,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == 0
                            ? Colors.blue
                            : Colors.grey[300], // First one active
                      ),
                    );
                  }),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // 5.5 Featured Services Section (Live from Firestore)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Featured Services',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/ListingScreen'),
                    child: const Text(
                      'See All',
                      style: TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 200,
              child: StreamBuilder<List<ServiceModel>>(
                stream: FirestoreService().getAllServices(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rawServices = snapshot.data ?? [];
                  final services = List<ServiceModel>.from(rawServices)
                    ..sort((a, b) {
                      final boostCmp = (b.hasActiveBoost ? 1 : 0).compareTo(a.hasActiveBoost ? 1 : 0);
                      if (boostCmp != 0) return boostCmp;
                      return b.rating.compareTo(a.rating);
                    });
                  if (services.isEmpty) {
                    return const Center(child: Text("No services available."));
                  }
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: services.length,
                    itemBuilder: (context, index) {
                      final service = services[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/DetailScreen',
                            arguments: service,
                          );
                        },
                        child: Container(
                          width: 160,
                          margin: const EdgeInsets.only(right: 15),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: Colors.white,
                            border: Border.all(
                              color: service.hasActiveBoost ? Colors.amber.shade400 : Colors.grey.shade300,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                blurRadius: 8,
                                spreadRadius: 1,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8.0), // Padding around image
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12), // Rounded corners for image
                                      child: _buildServiceImage(service, double.infinity, 90),
                                    ),
                                    if (service.hasActiveBoost)
                                      Positioned(
                                        top: 6,
                                        right: 6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.shade100,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Featured',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.amber.shade900,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      service.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "PKR ${service.price}",
                                      style: const TextStyle(
                                        color: Color(0xFF00675B),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 30),

            // 6. Active Booking Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Active Booking',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, '/ActiveBooking');
                    },
                    child: const Text(
                      'See All',
                      style: TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: FirestoreService().getBookings(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final bookings = snapshot.data ?? [];
                  if (bookings.isEmpty) {
                    return const Center(child: Text("No active bookings."));
                  }

                  // Show only the FIRST (latest) booking
                  final booking = bookings.first;
                  final serviceImage = booking['serviceImage'] as String?;
                  final title = booking['title'] ?? 'Service';
                  final price = booking['price'] ?? '0';

                  return ActiveBookingCard(
                    imageWidget: _buildBookingImage(serviceImage, 150, 100),
                    title: title,
                    price: "PKR $price",
                    onViewDetails: () {
                      _showBookingDetailsDialog(context, booking);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // 7. Transaction History Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Transaction History',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, '/TransationScreen');
                    },
                    child: const Text(
                      'See All',
                      style: TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: StreamBuilder<List<TransactionModel>>(
                stream: FirestoreService().getTransactions(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final transactions = snapshot.data ?? [];
                  if (transactions.isEmpty) {
                    return const Center(child: Text("No transactions yet."));
                  }

                  // Show only the FIRST (latest) transaction
                  final transaction = transactions.first;
                  return TransactionHistoryCard(
                    eventName: transaction.title,
                    amount: "PKR ${transaction.amount}",
                    status: transaction.status,
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
      // IMPORTANT: Remove the BottomNavBar here.
      // This HomePage widget is now a child of the main BottomNavBar widget.
      // Having another BottomNavBar here will cause issues.
      // bottomNavigationBar: BottomNaviBar(),
      // <--- REMOVE THIS LINE
    );
  }

  Widget _buildServiceImage(ServiceModel service, double width, double height) {
    if (service.imageBase64 != null && service.imageBase64!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(service.imageBase64!),
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(width, height),
        );
      } catch (e) {
        debugPrint("Image Decode Error: $e");
      }
    }
    
    if (service.imageUrl != null && service.imageUrl!.isNotEmpty) {
      return service.imageUrl!.startsWith('http')
          ? Image.network(
              service.imageUrl!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _buildPlaceholder(width, height),
            )
          : Image.asset(
              service.imageUrl!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _buildPlaceholder(width, height),
            );
    }

    return _buildPlaceholder(width, height);
  }

  Widget _buildPlaceholder(double width, double height) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image_not_supported, color: Colors.grey),
    );
  }

  Widget _buildBookingImage(String? imageUrl, double width, double height) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return Image.asset('assets/images/booking4.png', width: width, height: height, fit: BoxFit.cover);
    }
    
    // Check if it's Base64
    if (imageUrl.length > 100 && !imageUrl.startsWith('http')) {
      try {
        return Image.memory(
          base64Decode(imageUrl),
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(width, height),
        );
      } catch (e) {
        debugPrint("Booking Image Decode Error: $e");
      }
    }

    if (imageUrl.startsWith('http')) {
      return Image.network(imageUrl, width: width, height: height, fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(width, height));
    }

    return Image.asset(imageUrl, width: width, height: height, fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(width, height));
  }

  void _showBookingDetailsDialog(BuildContext context, Map<String, dynamic> booking) {
    final title = booking['title'] ?? 'Service';
    final price = booking['price'] ?? '0';
    final status = booking['bookingStatus'] ?? 'Pending';
    final location = booking['location'] ?? 'Not specified';
    final description = booking['description'] ?? 'No additional description.';
    final rawTs = booking['timestamp'] ?? booking['createdAt'];
    final createdAt = rawTs is Timestamp
        ? rawTs.toDate().toString().substring(0, 16)
        : 'N/A';
        
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow("Status", _buildStatusBadge(status), Icons.info_outline),
            const SizedBox(height: 12),
            _buildDetailRow("Price", Text("PKR $price", style: const TextStyle(fontWeight: FontWeight.bold)), Icons.payments_outlined),
            const SizedBox(height: 12),
            _buildDetailRow("Location", Text(location), Icons.location_on_outlined),
            const SizedBox(height: 12),
            _buildDetailRow("Date", Text(createdAt), Icons.calendar_today_outlined),
            const Divider(height: 24),
            const Text("Description:", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(description, style: const TextStyle(color: Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, Widget content, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF00675B)),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
            content,
          ],
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = status == 'Active' ? Colors.green : Colors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color, width: 0.5),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}

// Reusable widget for 3 Easy Steps items
class StepItem extends StatelessWidget {
  final String image;
  final String title;
  final String description;

  const StepItem({
    super.key,
    required this.image,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.black.withOpacity(0.2), width: 1),
        // 20% black outline
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(image, width: 40, height: 40),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(description, style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Booking ky lia image or text ko handle kia ha ha
class CategoryGridItem extends StatelessWidget {
  final String title;
  final String imageUrl;

  const CategoryGridItem({
    super.key,
    required this.title,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        // Adding a border here for outline effect around the entire grid item
        // border: Border.all(color: Colors.black.withOpacity(0.2), width: 1),
        // 20% black outline
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 5,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // Image as background
            Positioned.fill(child: Image.asset(imageUrl, fit: BoxFit.cover)),

            // Text at bottom of image (semi-transparent background)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 6.0,
                  horizontal: 8.0,
                ),
                color: Colors.black.withOpacity(0.5),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// BottomNavBar has been moved to its own file (e.g., bottom_nav_bar.dart)
// and is intended to wrap all these screens. So, it should not be defined here.
// But keeping it for context if it's currently in the same file.
// If it's in a separate file, remove this entire class definition.
// class BottomNavBar extends StatefulWidget {
//   const BottomNavBar({super.key});
//
//   @override
//   State<BottomNavBar> createState() => _BottomNavBarState();
// }
//
// class _BottomNavBarState extends State<BottomNavBar> {
//   int _selectedIndex = 0;
//
//   void _onItemTapped(int index) {
//     setState(() {
//       _selectedIndex = index;
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: const BoxDecoration(
//         color: const Color(0xFF2F8283),
//         boxShadow: [BoxShadow(color: Colors.white, blurRadius: 10)],
//         borderRadius: BorderRadius.only(
//           topLeft: Radius.circular(20),
//           topRight: Radius.circular(20),
//         ),
//       ),
//       child: BottomNavigationBar(
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//         type: BottomNavigationBarType.fixed,
//         currentIndex: _selectedIndex,
//         selectedItemColor: Colors.blueAccent,
//         unselectedItemColor: Colors.white,
//         onTap: _onItemTapped,
//         showSelectedLabels: false,
//         showUnselectedLabels: false,
//         items: <BottomNavigationBarItem>[
//           BottomNavigationBarItem(
//             icon: Image.asset(
//               'assets/images/naHome.png',
//               height: 24,
//               width: 24,
//               color: _selectedIndex == 0 ? Colors.blueAccent : Colors.white,
//             ),
//             label: '',
//           ),
//           BottomNavigationBarItem(
//             icon: Image.asset(
//               'assets/images/Mail.png',
//               height: 24,
//               width: 24,
//               color: _selectedIndex == 1 ? Colors.blueAccent : Colors.white,
//             ),
//             label: '',
//           ),
//           BottomNavigationBarItem(
//             icon: Image.asset(
//               'assets/images/Bell.png',
//               height: 24,
//               width: 24,
//               color: _selectedIndex == 2 ? Colors.blueAccent : Colors.white,
//             ),
//             label: '',
//           ),
//           BottomNavigationBarItem(
//             icon: Image.asset(
//               'assets/images/Heart.png',
//               height: 24,
//               width: 24,
//               color: _selectedIndex == 3 ? Colors.blueAccent : Colors.white,
//             ),
//             label: '',
//           ),
//           BottomNavigationBarItem(
//             icon: CircleAvatar(
//               radius: 12,
//               backgroundImage: AssetImage('assets/images/Avatar.png'),
//             ),
//             label: '',
//           ),
//         ],
//       ),
//     );
//   }
// }

class TransactionHistoryCard extends StatelessWidget {
  final String eventName;
  final String amount;
  final String status;

  const TransactionHistoryCard({
    super.key,
    required this.eventName,
    required this.amount,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // Changed from Card directly to Container for explicit border control
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.black.withOpacity(0.2), width: 1),
        // 20% black outline
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eventName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Amount:',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  SizedBox(width: 30),
                  Text(
                    amount,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                   Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Status:',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  SizedBox(width: 36),
                  Text(
                    status,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: (status == 'Delivered' || status == 'Completed')
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                ],
              ),
                ],
              ),
             
            ],
          ),
        ],
      ),
    );
  }
}

class ActiveBookingCard extends StatelessWidget {
  final Widget imageWidget;
  final String title;
  final String price;
  final VoidCallback onViewDetails;

  const ActiveBookingCard({
    super.key,
    required this.imageWidget,
    required this.title,
    required this.price,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.black.withOpacity(0.2), width: 1),
        // 20% black outline
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: imageWidget,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  price,
                  style: const TextStyle(
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: onViewDetails,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2F8283),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Text(
                        'View Details',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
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

import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'custom_nav_bar.dart';
// import 'NavigationBar.dart';
import 'ServicesListingScreen.dart'; // Make sure this path is correct

// Assuming BottomNavBar is defined in a separate file, e.g., 'bottom_nav_bar.dart'
// If it's in the same file as HomePage, you can remove this import.
// For a multi-file project, ensure correct import:
// import 'package:your_app_name/bottom_nav_bar.dart'; // Adjust path if needed

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key}); // Added Key and super call


  @override
  State<CustomerDashboard> createState() => _CustomerDashboard();
}

class _CustomerDashboard extends State<CustomerDashboard> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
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
    return Scaffold(
      backgroundColor: Colors.white, // Set Scaffold background to white
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white, // Ensure AppBar background is white
        elevation: 0, // Remove shadow from AppBar
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'WellCome',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 1. Horizontal Scrollable Banners (PageView)
            SizedBox(
              height: 150,
              child: PageView.builder(
                controller: _controller,
                itemCount: banners.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.asset(
                        banners[index],
                        fit: BoxFit.cover,
                        width:
                        250, // Keep or set to double.infinity if you want it to stretch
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
                itemCount: 6,
                itemBuilder: (context, index) {
                  final titles = [
                    'Real State',
                    'Car Rental',
                    'House Rental',
                    'Photographer',
                    'Cafe & restaurants',
                    'Flight Booking',
                  ];

                  final imagePaths = [
                    'assets/images/booking1.png',
                    'assets/images/booking2.png',
                    'assets/images/booking3.png',
                    'assets/images/booking4.png',
                    'assets/images/booking5.png',
                    'assets/images/booking6.png',
                  ];

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ServicesListingScreen(),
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
                    // Corrected image paths to be assets
                    image: 'assets/images/tripstep3.png',
                    title: 'Choose Destination',
                    description:
                    'Lorem ipsum dolor sit amet, consectetur\n adipiscing elit. Lana, tortor tempus.',
                  ),
                  const SizedBox(height: 10),
                  StepItem(
                    image: 'assets/images/tripstep2.png',
                    title: 'Make Payment',
                    description:
                    'Lorem ipsum dolor sit amet, consectetur \n adipiscing elit. Lana, tortor tempus.',
                  ),
                  const SizedBox(height: 10),
                  StepItem(
                    image: 'assets/images/tripstep1.png',
                    title: 'Reach Airport on Selected Date',
                    description:
                    'Lorem ipsum dolor sit amet, consectetur  \n adipiscing elit. Lana, tortor tempus.',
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

                  return Container(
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
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/ActiveBooking');
                    },
                    child: const Text(
                      'See All',
                      style: TextStyle(color: Colors.blueAccent),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ActiveBookingCard(
                imageUrl: 'assets/images/booking4.png',
                title: 'Event Photographer',
                price: 'PKR 15000/Event',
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
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/TransationScreen');
                    },
                    child: const Text(
                      'See All',
                      style: TextStyle(color: Colors.blueAccent),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),

            // Transaction History Card Example
            Card(
              color: Colors.white,
              // Card itself is white
              margin: const EdgeInsets.symmetric(
                vertical: 8.0,
                horizontal: 16.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: BorderSide(
                  color: Colors.black.withOpacity(0.2), // 20% black outline
                  width: 1.0,
                ),
              ),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Spacious Family house',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Row(
                      children: [
                        const Text('Amount : '),
                        const SizedBox(width: 94),
                        Text(
                          'PKR 75000',
                          style: const TextStyle(fontWeight: FontWeight.normal),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1.0),
                    Row(
                      children: [
                        const Text('Date : '),
                        const SizedBox(width: 114),
                        Text(
                          '12-06-2025',
                          style: const TextStyle(fontWeight: FontWeight.normal),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1.0),
                    Row(
                      children: [
                        const Text(
                          'Status : ',
                          style: TextStyle(color: Colors.green),
                        ),
                        const SizedBox(width: 104),
                        Text(
                          'Completed',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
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
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Amount:',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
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
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Status:',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  Text(
                    status,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: status == 'Delivered'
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
    );
  }
}

class ActiveBookingCard extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String price;

  const ActiveBookingCard({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.price,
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
            child: Image.asset(
              imageUrl,
              width: 150,
              height: 100,
              fit: BoxFit.cover,
            ),
          ),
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
                const SizedBox(height: 2),
                Text(
                  price,
                  style: const TextStyle(
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

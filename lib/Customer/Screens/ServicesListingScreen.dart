import 'package:flutter/material.dart';
// import 'user_custom_nav_bar.dart'; 
import 'package:elite_services_hub/models/service.dart';
// 1. Service Model (File mein sirf ek baar)

class ServicesListingScreen extends StatefulWidget {
  const ServicesListingScreen({Key? key}) : super(key: key);

  @override
  State<ServicesListingScreen> createState() => _ServicesListingScreenState();
}

class _ServicesListingScreenState extends State<ServicesListingScreen> {
  late List<bool> isSavedList;

  // ✅ 5 New Services added (Total 7)
  final List<Service> services = [
    Service(
      title: 'Spacious Family house',
      price: 'PKR 75000/month',
      location: 'Lahore',
      rating: 4.8,
      imagePath: 'assets/images/booking1.png',
      contact: '03001234567',
      accountNo: 'PK70MEZN00112233',
      description: 'A beautiful 5-bedroom house with a garden and parking.',
      timeRange: 'Available 24/7',
    ),
    Service(
      title: 'Luxury Car Rental',
      price: 'PKR 5000/Day',
      location: 'Karachi',
      rating: 4.6,
      imagePath: 'assets/images/car.jpeg',
      contact: '03001234567',
      accountNo: 'PK70HBL00112233',
      description: 'Rent the latest models of Civic, Corolla, or Sportage.',
    ),
    Service(
      title: 'Home Deep Cleaning',
      price: 'PKR 8000/Service',
      location: 'Islamabad',
      rating: 4.9,
      imagePath: 'assets/images/booking4.png',
      contact: '03112233445',
      accountNo: 'PK12UBL00445566',
      description: 'Professional deep cleaning for your house or office.',
    ),
    Service(
      title: 'Expert Electrician',
      price: 'PKR 1500/Visit',
      location: 'Lahore',
      rating: 4.7,
      imagePath: 'assets/images/booking1.png',
      contact: '03215566778',
      accountNo: 'PK44BAHL00998877',
      description: 'UPS repair, wiring, and all types of electrical work.',
    ),
    Service(
      title: 'Professional Makeup Artist',
      price: 'PKR 12000/Event',
      location: 'Faisalabad',
      rating: 5.0,
      imagePath: 'assets/images/booking4.png',
      contact: '03339988776',
      accountNo: 'PK55HBL00112299',
      description: 'Bridal and party makeup by certified professionals.',
    ),
    Service(
      title: 'Catering & Food Service',
      price: 'PKR 1200/Plate',
      location: 'Multan',
      rating: 4.5,
      imagePath: 'assets/images/car.jpeg',
      contact: '03451122334',
      accountNo: 'PK88MEZN00776655',
      description: 'Delicious Desi and Chinese food for your events.',
    ),
    Service(
      title: 'Graphic Design Studio',
      price: 'PKR 3000/Logo',
      location: 'Remote',
      rating: 4.9,
      imagePath: 'assets/images/aroplan.jpeg',
      contact: '03008877665',
      accountNo: 'PK99UBL00332211',
      description: 'Custom logos, branding, and social media designs.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    isSavedList = List<bool>.filled(services.length, false);
  }

  @override
  Widget build(BuildContext context) {
    const Color tealGreen = Color(0xFF328484);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Services', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Search Bar Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search for services...',
                prefixIcon: const Icon(Icons.search, color: tealGreen),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: services.length,
              itemBuilder: (context, index) {
                return _buildServiceCard(services[index], index, tealGreen);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(Service service, int index, Color themeColor) {
    return StatefulBuilder(
      builder: (context, setStateInternal) {
        double scale = 1.0;
        return MouseRegion(
          onEnter: (_) => setStateInternal(() => scale = 1.02),
          onExit: (_) => setStateInternal(() => scale = 1.0),
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 200),
            child: GestureDetector(
              // ✅ Poore Card par click karne se Detail Screen open hogi
              onTap: () {
                Navigator.pushNamed(context, '/DetailScreen', arguments: service);
              },
              child: Card(
                color: Colors.white,
                margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15.0),
                  side: BorderSide(color: Colors.black.withOpacity(0.05)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      // ✅ Hero Animation for Image
                      Hero(
                        tag: 'service-${service.title}-$index',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12.0),
                          child: Image.asset(
                            service.imagePath,
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              service.price,
                              style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                Text(service.location, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                const Spacer(),
                                const Icon(Icons.star, size: 14, color: Colors.amber),
                                Text(' ${service.rating}', style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      isSavedList[index] = !isSavedList[index];
                                    });
                                  },
                                  child: Icon(
                                    isSavedList[index] ? Icons.bookmark : Icons.bookmark_border,
                                    color: isSavedList[index] ? themeColor : Colors.grey,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: themeColor,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  ),
                                  onPressed: () {
                                    Navigator.pushNamed(context, '/DetailScreen', arguments: service);
                                  },
                                  child: const Text('View Details', style: TextStyle(fontSize: 11)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
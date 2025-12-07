// lib/screens/services_listing_screen.dart
import 'package:flutter/material.dart';

// import '../models/service.dart';
import 'ServiceDetailsScreen.dart';
// Make sure to import

class ServicesListingScreen extends StatefulWidget {
  const ServicesListingScreen({Key? key}) : super(key: key);

  @override
  State<ServicesListingScreen> createState() => _ServicesListingScreenState();
}

// lib/models/service.dart

late List<bool> isSavedList;

class _ServicesListingScreenState extends State<ServicesListingScreen> {
  @override
  void initState() {
    super.initState();
    isSavedList = List<bool>.filled(services.length, false);
  }

  // Dummy data for demonstration. In a real app, this would come from an API or database.
  final List<Service> services = [
    Service(
      title: 'Spacious Family house',
      price: 'PKR 75000/month',
      location: 'Lahore',
      rating: 4.8,
      imagePath: 'assets/images/booking1.png',
      // Use your actual asset paths
      contact: '03********',
      accountNo: '333093********',
      description: 'About this topic its benefit etc',
      timeRange: 'Mon-Fri, 10am-6pm',
    ),
    Service(
      title: 'Luxury Car Rental',
      price: 'PKR 5000/Day',
      location: 'Lahore',
      // Assuming for now, update as needed
      rating: 4.8,
      imagePath: 'assets/images/car.jpeg',
      // Use your actual asset paths
      contact: '03********',
      accountNo: '333093********',
      description: 'Rent luxury cars for your events.',
    ),
    Service(
      title: 'Event Photographer',
      price: 'PKR 15000/Event',
      location: 'Lahore',
      // Assuming for now, update as needed
      rating: 4.8,
      imagePath: 'assets/images/booking4.png',
      // Use your actual asset paths
      contact: '03********',
      accountNo: '333093********',
      description: 'Professional event photography services.',
    ),
    Service(
      title: 'Lahore to Multan',
      price: 'PKR 15000/ticket',
      location: 'Lahore',
      // This is departure, destination is Multan
      rating: 4.8,
      imagePath: 'assets/images/aroplan.jpeg',
      // Use your actual asset paths
      contact: '03********',
      accountNo: '333093********',
      description: 'Flight from Lahore to Multan.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Setting the screen background to white
      appBar: AppBar(automaticallyImplyLeading: false),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 18.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const Text(
                  'Services Listing',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search Services',
                prefixIcon: const Icon(Icons.menu),
                suffixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                // --- Start of modifications for border opacity ---
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide(
                    color: Colors.black.withOpacity(0.2),
                    // Border with 20% opacity
                    width: 1.0,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide(
                    color: Colors.black.withOpacity(0.5),
                    // A slightly more opaque border when focused
                    width: 1.0,
                  ),
                ),
                // This `border` property is the fallback. It's good to keep it consistent.
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide(
                    color: Colors.black.withOpacity(0.2),
                    width: 1.0,
                  ),
                ),
                // --- End of modifications ---
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: services.length,
              itemBuilder: (context, index) {
                final service = services[index];
                return Card(
                  color: Colors.white,
                  // Removed color: Colors.white as the default card color is white
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                    side: BorderSide(
                      color: Colors.black.withOpacity(0.2),
                      // Border with 20% opacity
                      width: 1.0,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: Image.asset(
                            service.imagePath,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                service.price,
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 16),
                                  const SizedBox(width: 4),
                                  Text(service.location),
                                ],
                              ),
                              const SizedBox(height: 4.0),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                    size: 16,
                                  ),
                                  Text('${service.rating}'),
                                ],
                              ),
                              const SizedBox(height: 8.0),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        isSavedList[index]
                                            ? Icons.bookmark
                                            : Icons.bookmark_border,
                                        color: isSavedList[index]
                                            ? Colors.black
                                            : Colors.grey,
                                        size: 24,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          isSavedList[index] =
                                              !isSavedList[index];
                                        });
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isSavedList[index]
                                                  ? 'Service Saved!'
                                                  : 'Service Unsaved!',
                                            ),
                                            duration: const Duration(
                                              milliseconds: 700,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 1.0),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pushNamed(
                                          context,
                                          '/DetailScreen',
                                          arguments: service,
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF2f8283,
                                        ),
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                          color: Colors.blue,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            18.0,
                                          ),
                                        ),
                                      ),
                                      child: const Text('view Details'),
                                    ),
                                  ],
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
            ),
          ),
          const SizedBox(height: 10.0),
          Center(child: Container(width: 150, height: 5, color: Colors.black)),
          const SizedBox(height: 10.0),
        ],
      ),
    );
  }
}

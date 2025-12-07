import 'package:flutter/material.dart';

// Dummy Service Listing Model for the list
// FIX 1: Added 'const' to the constructor
class ProviderListing {
  final String category;
  final String title;
  final String price;
  final String location;
  final String hours;
  final String description;
  final String imageAsset; // Placeholder image asset

  const ProviderListing({ // Added const here
    required this.category,
    required this.title,
    required this.price,
    required this.location,
    required this.hours,
    required this.description,
    required this.imageAsset,
  });
}

class MyListingScreen extends StatelessWidget {
  const MyListingScreen({Key? key}) : super(key: key);

  // --- Dummy Data matching the screenshot ---
  // FIX 2: Now the data list is valid const
  final List<ProviderListing> listings = const [
    ProviderListing(
      category: "Real State",
      title: "Spacious Family House",
      price: "PKR 75000/month",
      location: "Lahore",
      hours: "Mon-Fri, 10am-5pm",
      description: "That is pedalous deal for special person that is amazing. So Come first and Buy it.",
      imageAsset: 'assets/real_estate.jpg', // Use a placeholder image/asset path
    ),
    ProviderListing(
      category: "Photography",
      title: "Event Photographer",
      price: "PKR 15000/Event",
      location: "Lahore",
      hours: "Mon-Fri, 10am-5pm",
      description: "That is pedalous deal for special person that is amazing. So Come first and Buy it.",
      imageAsset: 'assets/photography.jpg',
    ),
    ProviderListing(
      category: "Flight Booking",
      title: "Lahore to Multan",
      price: "PKR 1500/ticket",
      location: "Lahore",
      hours: "Mon-Fri, 10am-6pm",
      description: "That is pedalous deal for special person that is amazing. So Come first and Buy it.",
      imageAsset: 'assets/flight_booking.jpg',
    ),
  ];
  // --- Colors ---
  final Color tealColor = const Color(0xFF008080);
  final Color greyBg = const Color(0xFFF0F0F0);

  @override
  Widget build(BuildContext context) {
    // Note: The original path error import was removed/commented out here.

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        // The title "My Listing" from the image
        title: const Text(
          "My Listing",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false, // Assuming this is a main screen tab
      ),
      body: Column(
        children: [
          // --- Search Bar Section ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: _buildSearchBar(),
          ),

          // --- Listing Cards List ---
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              itemCount: listings.length,
              itemBuilder: (context, index) {
                // FIX 3: Passing context to _buildListingCard
                return _buildListingCard(context, listings[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- Widget Builders ---

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      decoration: BoxDecoration(
        color: greyBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const TextField(
        decoration: InputDecoration(
          hintText: "Search Services",
          border: InputBorder.none,
          prefixIcon: Icon(Icons.menu, color: Colors.grey),
          suffixIcon: Icon(Icons.search, color: Colors.grey),
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
        style: TextStyle(fontSize: 16),
      ),
    );
  }

  // FIX 4: Added BuildContext context as a required argument
  Widget _buildListingCard(BuildContext context, ProviderListing listing) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.only(bottom: 20),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Title
            Text(
              listing.category,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const Divider(height: 10, color: Colors.transparent),

            // Image and Details Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Placeholder
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                    // In a real app, use Image.network or Image.asset here
                  ),
                  child: Center(
                    // Icon placeholder simulating the image type
                    child: Icon(
                      _getIconForCategory(listing.category),
                      size: 40,
                      color: tealColor.withOpacity(0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Details Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Price (Bold and Teal)
                      Text(
                        listing.price,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: tealColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Location and Hours
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(listing.location, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(Icons.schedule, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(listing.hours, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Description
            Text(
              listing.description,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 15),

            // Button
            Align(
              alignment: Alignment.center,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Action for Proceed to Payment
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Proceeding to payment for: ${listing.title}")),
                  );
                },
                icon: const Icon(Icons.payment, size: 18),
                label: const Text(
                  "Proceed to Payment",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: tealColor,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper function to get relevant icon for better placeholder visualization
  IconData _getIconForCategory(String category) {
    if (category.contains("State")) return Icons.house;
    if (category.contains("Photography")) return Icons.camera_alt;
    if (category.contains("Flight")) return Icons.flight;
    return Icons.business_center;
  }
}
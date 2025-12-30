import 'package:flutter/material.dart';

// ---------------------------------------------------------
// 1. PROVIDER LISTING MODEL
// ---------------------------------------------------------
class ProviderListing {
  final String id; // Dashbord logic ke liye ID zaroori hai
  final String category;
  final String title;
  final String price;
  final String location;
  final String hours;
  final String description;
  final String imageAsset;

  const ProviderListing({
    required this.id,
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
  const MyListingScreen({super.key});

  // --- Dummy Data (Different images for each service) ---
  final List<ProviderListing> listings = const [
    ProviderListing(
      id: "101",
      category: "Real State",
      title: "Spacious Family House",
      price: "PKR 75000/month",
      location: "Lahore",
      hours: "Mon-Fri, 10am-5pm",
      description: "That is pedalous deal for special person that is amazing. So Come first and Buy it.",
      imageAsset: 'https://images.unsplash.com/photo-1568605114967-8130f3a36994?q=80&w=500',
    ),
    ProviderListing(
      id: "102",
      category: "Photography",
      title: "Event Photographer",
      price: "PKR 15000/Event",
      location: "Lahore",
      hours: "Mon-Fri, 10am-5pm",
      description: "That is pedalous deal for special person that is amazing. So Come first and Buy it.",
      imageAsset: 'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?q=80&w=500',
    ),
    ProviderListing(
      id: "103",
      category: "Flight Booking",
      title: "Lahore to Multan",
      price: "PKR 1500/ticket",
      location: "Lahore",
      hours: "Mon-Fri, 10am-6pm",
      description: "That is pedalous deal for special person that is amazing. So Come first and Buy it.",
      imageAsset: 'https://images.unsplash.com/photo-1436491865332-7a61a109c0f2?q=80&w=500',
    ),
  ];

  final Color tealColor = const Color(0xFF1E5F5D);
  final Color greyBg = const Color(0xFFF0F0F0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Listing", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context), // Dashboard wapis jane ke liye
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: _buildSearchBar(),
          ),

          // Listing Cards
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              itemCount: listings.length,
              itemBuilder: (context, index) {
                // Humne card ko alag animated widget mein wrap kiya hai
                return _AnimatedListingCard(
                  listing: listings[index],
                  tealColor: tealColor,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      decoration: BoxDecoration(color: greyBg, borderRadius: BorderRadius.circular(10)),
      child: const TextField(
        decoration: InputDecoration(
          hintText: "Search Services",
          border: InputBorder.none,
          prefixIcon: Icon(Icons.menu, color: Colors.grey),
          suffixIcon: Icon(Icons.search, color: Colors.grey),
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// 2. ANIMATED LISTING CARD (Hover/Touch Move Logic)
// ---------------------------------------------------------
class _AnimatedListingCard extends StatefulWidget {
  final ProviderListing listing;
  final Color tealColor;

  const _AnimatedListingCard({required this.listing, required this.tealColor});

  @override
  State<_AnimatedListingCard> createState() => _AnimatedListingCardState();
}

class _AnimatedListingCardState extends State<_AnimatedListingCard> {
  bool _isHovered = false; // Hover state track karne ke liye

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isHovered = true),
        onTapUp: (_) => setState(() => _isHovered = false),
        onTapCancel: () => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          // Hover hone par card thoda upar move (translate) hoga aur zoom feel dega
          transform: _isHovered
              ? (Matrix4.identity()..translate(0, -5, 0)..scale(1.02))
              : Matrix4.identity(),
          margin: const EdgeInsets.only(bottom: 20),
          child: Card(
            elevation: _isHovered ? 12 : 4, // Shadow bhi change hogi
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.listing.category, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // IMAGE SECTION: Load Slowly Animation
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 100, height: 100,
                          child: Image.network(
                            widget.listing.imageAsset,
                            fit: BoxFit.cover,
                            // Image loading animation (Slowly fade-in)
                            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                              return AnimatedOpacity(
                                opacity: frame == null ? 0 : 1,
                                duration: const Duration(seconds: 2), // 2 seconds mein load hogi
                                curve: Curves.easeIn,
                                child: child,
                              );
                            },
                            // Loading spinner jab tak image load nahi hoti
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Container(color: Colors.grey[200], child: const Center(child: CircularProgressIndicator(strokeWidth: 2)));
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // DETAILS SECTION
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.listing.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(widget.listing.price, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: widget.tealColor)),
                            const SizedBox(height: 4),
                            _buildIconText(Icons.location_on, widget.listing.location),
                            _buildIconText(Icons.schedule, widget.listing.hours),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(widget.listing.description, style: const TextStyle(fontSize: 13, color: Colors.black87), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 15),
                  // PROCEED BUTTON: Fixed Navigation Route
                  Align(
                    alignment: Alignment.center,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // FIX: Ab ye activation ads screen par le jayega
                        Navigator.pushNamed(context, '/activation_ads');
                      },
                      icon: const Icon(Icons.payment, size: 18),
                      label: const Text("Proceed to Payment", style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.tealColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(200, 45),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconText(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      ],
    );
  }
}
import 'package:flutter/material.dart';

// --- Service Data Model ---
class ActiveService {
  final String title;
  final String category;
  final String price;
  final String location;
  final String schedule;
  final String description;
  final String bookingStatus;
  final String imageUrl;
  final bool canEdit; // Some services (like Flight Booking) might only be view/deactivate

  const ActiveService({
    required this.title,
    required this.category,
    required this.price,
    required this.location,
    required this.schedule,
    required this.description,
    required this.bookingStatus,
    required this.imageUrl,
    this.canEdit = true,
  });
}

class MyActiveServiceScreen extends StatefulWidget {
  const MyActiveServiceScreen({Key? key}) : super(key: key);

  @override
  State<MyActiveServiceScreen> createState() => _MyActiveServiceScreenState();
}

class _MyActiveServiceScreenState extends State<MyActiveServiceScreen> {
  // --- Theme Colors ---
  final Color primaryColor = const Color(0xFF008080); // Teal
  final Color pendingColor = const Color(0xFFE6A700); // Orange/Yellow
  final Color activeColor = const Color(0xFF00C853); // Green

  // --- Dummy Data ---
  List<ActiveService> services = [
    const ActiveService(
      title: "Spacious Family house",
      category: "Real State",
      price: "PKR 75000/month",
      location: "Lahore",
      schedule: "Mon–Fri, 10am–5pm",
      description: "That is perilous deal for special person that is amazing. So Come first and Buy it.",
      bookingStatus: "Pending",
      imageUrl: "https://placehold.co/600x400/008080/ffffff?text=Real+Estate",
      canEdit: true,
    ),
    const ActiveService(
      title: "Lahore to Multan",
      category: "Flight Booking",
      price: "PKR 15000/ticket",
      location: "Lahore",
      schedule: "Mon–Fri, 10am–6pm",
      description: "That is perilous deal for special person that is amazing. So Come first and Buy it.",
      bookingStatus: "Active",
      imageUrl: "https://placehold.co/600x400/008080/ffffff?text=Flight+Booking",
      canEdit: false,
    ),
  ];

  // --- Function to Show Deactivate Confirmation Dialog ---
  void _showDeactivateConfirmation(BuildContext context, ActiveService service) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(0),
          content: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top header style for Deactivate Service (light blue background)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "Deactivate Service",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: primaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Text(
                  "Are you Sure you want to deactivate this service?",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade800),
                ),
                const SizedBox(height: 25),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Cancel Button
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: BorderSide(color: primaryColor),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text("Cancel"),
                    ),

                    // Deactivate Button (The destructive action)
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop(); // Close confirmation dialog
                        _showDeactivateSuccess(context, service); // Show success message
                        _handleDeactivation(service); // Perform state update
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 5,
                      ),
                      child: const Text("Deactivate"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Function to Show Deactivate Success Message ---
  void _showDeactivateSuccess(BuildContext context, ActiveService service) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        // Use Future.delayed to auto-close the dialog after a few seconds
        Future.delayed(const Duration(seconds: 3), () {
          Navigator.of(context).pop(true);
        });

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(0),
          content: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                  decoration: BoxDecoration(
                    color: activeColor.withOpacity(0.1), // Greenish background for success
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "Deactivate Service",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: activeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  "Your Service are Deactivate", // Keeping the exact spelling from the screenshot
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 10),
                const LinearProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                  backgroundColor: Colors.grey,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Function to handle the actual deactivation (State Update Simulation) ---
  void _handleDeactivation(ActiveService service) {
    setState(() {
      // In a real app, you would make an API call here.
      // For simulation, we'll remove the service from the active list.
      services.removeWhere((s) => s.title == service.title);
    });
  }

  // --- Widget to display a single service card ---
  Widget _buildServiceCard(ActiveService service) {
    Color statusColor = service.bookingStatus == 'Pending' ? pendingColor : activeColor;

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Section (Image, Price, Title)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Placeholder
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    service.imageUrl,
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 90,
                      height: 90,
                      color: Colors.grey.shade200,
                      child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                    ),
                  ),
                ),
                const SizedBox(width: 15),

                // Details Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.category,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        service.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.monetization_on, size: 16, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            service.price,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.access_time, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            service.schedule,
                            style: const TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20, thickness: 1),

            // Description
            Text(
              service.description,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Booking Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Booking Status :",
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: statusColor, width: 1),
                  ),
                  child: Text(
                    service.bookingStatus,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (service.canEdit)
                  _buildActionButton("Edit", Icons.edit, Colors.grey.shade700, () {
                    // Navigate to Edit Screen
                  }),
                if (service.canEdit) const SizedBox(width: 10),

                // View/Deactivate Button
                if (!service.canEdit)
                  _buildActionButton("View", Icons.visibility, primaryColor, () {
                    // Navigate to View Screen
                  }),
                if (!service.canEdit) const SizedBox(width: 10),

                _buildActionButton(
                  "Deactivate",
                  Icons.cancel,
                  Colors.red.shade700,
                      () => _showDeactivateConfirmation(context, service),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper for small action buttons ---
  Widget _buildActionButton(String text, IconData icon, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(text),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  // --- Search Bar Widget ---
  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: "Search Services",
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: const Icon(Icons.menu, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "My Active Service",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: ListView.builder(
                  itemCount: services.length,
                  itemBuilder: (context, index) {
                    return _buildServiceCard(services[index]);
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
import 'package:flutter/material.dart';

// Enum for Service Status to handle color and text logic easily
enum ServiceStatus { pending, rejected, active }

// Service Model
class ProviderService {
  final String title;
  final String category;
  final ServiceStatus status;
  final String? rejectionReason;

  const ProviderService({
    required this.title,
    required this.category,
    required this.status,
    this.rejectionReason,
  });
}

class ApproveServicesScreen extends StatelessWidget {
  const ApproveServicesScreen({Key? key}) : super(key: key);

  // --- Theme Colors ---
  final Color primaryColor = const Color(0xFF008080); // Teal
  final Color pendingColor = const Color(0xFFE6A700); // Orange/Yellow for Pending
  final Color rejectedColor = Colors.red;
  final Color activeColor = const Color(0xFF008080); // Teal for Active

  // --- Dummy Data ---
  final List<ProviderService> services = const [
    ProviderService(
      title: "Spacious Family house",
      category: "Real State",
      status: ServiceStatus.pending,
      rejectionReason: null,
    ),
    ProviderService(
      title: "Event Photographer",
      category: "Photography",
      status: ServiceStatus.rejected,
      rejectionReason: "Picture quality is Low",
    ),
    ProviderService(
      title: "Lahore to Multan",
      category: "Flight Booking",
      status: ServiceStatus.active,
      rejectionReason: null,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Approve Services",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // --- Search Bar ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: _buildSearchBar(),
          ),

          // --- Service Cards List ---
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              itemCount: services.length,
              itemBuilder: (context, index) {
                return _buildServiceCard(context, services[index]);
              },
            ),
          ),

          // --- Chat with Admin Button ---
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Opening Chat with Admin...")),
                );
              },
              icon: const Icon(Icons.chat_bubble_outline, size: 20),
              label: const Text(
                "Chat with Admin",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Search Bar Widget ---
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300)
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

  // --- Individual Service Card Widget ---
  Widget _buildServiceCard(BuildContext context, ProviderService service) {
    Color statusColor = Colors.grey;
    String statusText = '';

    // Determine status color and text
    switch (service.status) {
      case ServiceStatus.pending:
        statusColor = pendingColor;
        statusText = "Pending Approval";
        break;
      case ServiceStatus.rejected:
        statusColor = rejectedColor;
        statusText = "Rejected";
        break;
      case ServiceStatus.active:
        statusColor = activeColor;
        statusText = "Active";
        break;
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.only(bottom: 20),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title and Category
            Text(
              service.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Category: ${service.category}",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),

            // Status Row
            Row(
              children: [
                Text(
                  "Status : ",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),

            // Rejection Reason (only visible if rejected)
            if (service.status == ServiceStatus.rejected && service.rejectionReason != null)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    const Text(
                      "Reason:",
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
                    ),
                    Text(
                      service.rejectionReason!,
                      style: TextStyle(fontSize: 14, color: rejectedColor),
                    ),
                  ],
                ),
              ),

            const Divider(height: 20),

            // Edit and Delete Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Edit Button
                ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Editing ${service.title}")),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: activeColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 3,
                  ),
                  child: const Text("Edit"),
                ),
                const SizedBox(width: 10),

                // Delete Button
                ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Deleting ${service.title}")),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rejectedColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 3,
                  ),
                  child: const Text("Delete"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
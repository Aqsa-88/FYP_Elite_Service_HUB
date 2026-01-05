import 'package:flutter/material.dart';

// Service Status Enum
enum ServiceStatus { pending, rejected, active }

// Updated Model to support deletion and passing data
class ProviderService {
  final String title;
  final String category;
  final ServiceStatus status;
  final String? rejectionReason;
  final String price; // Adding fields for edit screen
  final String location;

  const ProviderService({
    required this.title,
    required this.category,
    required this.status,
    required this.price,
    required this.location,
    this.rejectionReason,
  });
}

class ApproveServicesScreen extends StatefulWidget {
  const ApproveServicesScreen({super.key});

  @override
  State<ApproveServicesScreen> createState() => _ApproveServicesScreenState();
}

class _ApproveServicesScreenState extends State<ApproveServicesScreen> {
  final Color primaryColor = const Color(0xFF008080);
  final Color pendingColor = const Color(0xFFE6A700);
  final Color rejectedColor = Colors.red;

  // Data List (List ko mutable banaya taake delete ho sake)
  List<ProviderService> services = [
    const ProviderService(
      title: "Spacious Family house",
      category: "Real State",
      status: ServiceStatus.pending,
      price: "75000",
      location: "Lahore",
    ),
    const ProviderService(
      title: "Event Photographer",
      category: "Photography",
      status: ServiceStatus.rejected,
      rejectionReason: "Picture quality is Low",
      price: "15000",
      location: "Karachi",
    ),
    const ProviderService(
      title: "Lahore to Multan",
      category: "Flight Booking",
      status: ServiceStatus.active,
      price: "25000",
      location: "All Pakistan",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
        appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black), // Back Arrow
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Approve Services",style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.black)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: _buildSearchBar(),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: services.length,
              itemBuilder: (context, index) {
                return _AnimatedServiceCard(
                  service: services[index],
                  primaryColor: primaryColor,
                  pendingColor: pendingColor,
                  rejectedColor: rejectedColor,
                  onDelete: () {
                    setState(() {
                      services.removeAt(index);
                    });
                  },
                );
              },
            ),
          ),
          // Chat with Admin Button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/message'),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text("Chat with Admin", style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
      child: const TextField(
        decoration: InputDecoration(
          hintText: "Search Services",
          border: InputBorder.none,
          prefixIcon: Icon(Icons.menu, color: Colors.grey),
          suffixIcon: Icon(Icons.search, color: Colors.grey),
          contentPadding: EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// ANIMATED SERVICE CARD WITH HOVER & LOGIC
// ---------------------------------------------------------
class _AnimatedServiceCard extends StatefulWidget {
  final ProviderService service;
  final Color primaryColor;
  final Color pendingColor;
  final Color rejectedColor;
  final VoidCallback onDelete;

  const _AnimatedServiceCard({
    required this.service,
    required this.primaryColor,
    required this.pendingColor,
    required this.rejectedColor,
    required this.onDelete,
  });

  @override
  State<_AnimatedServiceCard> createState() => _AnimatedServiceCardState();
}

class _AnimatedServiceCardState extends State<_AnimatedServiceCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    String statusText;

    switch (widget.service.status) {
      case ServiceStatus.pending:
        statusColor = widget.pendingColor;
        statusText = "Pending Approval";
        break;
      case ServiceStatus.rejected:
        statusColor = widget.rejectedColor;
        statusText = "Rejected";
        break;
      case ServiceStatus.active:
        statusColor = widget.primaryColor;
        statusText = "Active";
        break;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(16),
        transform: _isHovered ? (Matrix4.identity()..translate(0, -3, 0)) : Matrix4.identity(),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: _isHovered ? widget.primaryColor : Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: _isHovered ? Colors.black12 : Colors.black.withOpacity(0.05),
              blurRadius: _isHovered ? 12 : 5,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.service.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text("Category: ${widget.service.category}", style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text("Status : ", style: TextStyle(fontWeight: FontWeight.w600)),
                Text(statusText, style: TextStyle(fontWeight: FontWeight.bold, color: statusColor)),
              ],
            ),
            if (widget.service.status == ServiceStatus.rejected && widget.service.rejectionReason != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text("Reason: ${widget.service.rejectionReason}", style: TextStyle(color: widget.rejectedColor, fontSize: 13)),
              ),
            const Divider(height: 25),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Edit Button: Only shows if NOT active
                if (widget.service.status != ServiceStatus.active)
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/add_services', arguments: widget.service);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: widget.primaryColor),
                    child: const Text("Edit", style: TextStyle(color: Colors.white)),
                  ),
                const SizedBox(width: 10),
                // Delete Button
                // --- Delete Button inside _AnimatedServiceCard ---
                ElevatedButton(
                  onPressed: () {
                    // 1. Confirmation Dialog show karein
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          title: const Text("Delete Service"),
                          content: const Text("Kya aap waqai is service ko delete karna chahte hain?"),
                          actions: [
                            // No Button
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("No", style: TextStyle(color: Colors.grey)),
                            ),
                            // Yes Button
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: widget.rejectedColor),
                              onPressed: () {
                                Navigator.pop(context); // Dialog band karein
                                widget.onDelete(); // Service delete karein

                                // 2. Success Message show karein
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Your Service Deleted Successfully"),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              },
                              child: const Text("Yes, Delete", style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        );
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.rejectedColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text("Delete", style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
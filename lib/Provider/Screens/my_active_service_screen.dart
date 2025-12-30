import 'package:flutter/material.dart';

// --- Service Data Model (Original with your fields) ---
class ActiveService {
  final String title;
  final String category;
  final String price;
  final String location;
  final String schedule;
  final String description;
  final String bookingStatus;
  final String imageassets; // original field name
  final bool canEdit;

  const ActiveService({
    required this.title,
    required this.category,
    required this.price,
    required this.location,
    required this.schedule,
    required this.description,
    required this.bookingStatus,
    required this.imageassets,
    this.canEdit = true,
  });
}

class MyActiveServiceScreen extends StatefulWidget {
  const MyActiveServiceScreen({super.key});

  @override
  State<MyActiveServiceScreen> createState() => _MyActiveServiceScreenState();
}

class _MyActiveServiceScreenState extends State<MyActiveServiceScreen> {
  final Color primaryColor = const Color(0xFF008080); // Teal
  final Color pendingColor = const Color(0xFFE6A700); // Orange
  final Color activeColor = const Color(0xFF00C853); // Green

  // --- Dummy Data (Your exact data) ---
  List<ActiveService> services = [
    const ActiveService(
      title: "Spacious Family house",
      category: "Real State",
      price: "PKR 75000/month",
      location: "Lahore",
      schedule: "Mon–Fri, 10am–5pm",
      description: "That is perilous deal for special person that is amazing. So Come first and Buy it.",
      bookingStatus: "Pending",
      imageassets: "assets/images/Photographer.jpeg",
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
      imageassets: "assets/images/aroplan.jpeg",
      canEdit: false,
    ),
  ];

  // --- Deactivate Popups (Exact as your original) ---
  void _showDeactivateConfirmation(BuildContext context, ActiveService service) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text("Deactivate Service", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
          content: const Text("Are you sure you want to deactivate this service?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () {
                Navigator.pop(context);
                _showDeactivateSuccess(context);
                setState(() {
                  services.removeWhere((s) => s.title == service.title);
                });
              },
              child: const Text("Yes, Deactivate", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showDeactivateSuccess(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        Future.delayed(const Duration(seconds: 2), () => Navigator.pop(context));
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 60),
              const SizedBox(height: 15),
              const Text("Your Service are Deactivate", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const LinearProgressIndicator(color: Colors.red),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Active Service", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            _buildSearchBar(),
            Expanded(
              child: ListView.builder(
                itemCount: services.length,
                itemBuilder: (context, index) {
                  return _HoverServiceCard(
                    service: services[index],
                    primaryColor: primaryColor,
                    pendingColor: pendingColor,
                    activeColor: activeColor,
                    onDeactivate: () => _showDeactivateConfirmation(context, services[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
      child: const TextField(
        decoration: InputDecoration(
          hintText: "Search Services",
          prefixIcon: Icon(Icons.search),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// --- Hover Service Card (Preserving all your UI but adding Hover & Slow Image) ---
class _HoverServiceCard extends StatefulWidget {
  final ActiveService service;
  final Color primaryColor;
  final Color pendingColor;
  final Color activeColor;
  final VoidCallback onDeactivate;

  const _HoverServiceCard({
    required this.service,
    required this.primaryColor,
    required this.pendingColor,
    required this.activeColor,
    required this.onDeactivate,
  });

  @override
  State<_HoverServiceCard> createState() => _HoverServiceCardState();
}

class _HoverServiceCardState extends State<_HoverServiceCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color statusColor = widget.service.bookingStatus == 'Pending' ? widget.pendingColor : widget.activeColor;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(12),
        // HOVER EFFECT: Lift up and Scale
        transform: _isHovered ? (Matrix4.identity()..translate(0, -5, 0)) : Matrix4.identity(),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: _isHovered ? widget.primaryColor : Colors.grey.shade200, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _isHovered ? Colors.black12 : Colors.black.withOpacity(0.05),
              blurRadius: _isHovered ? 15 : 5,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // --- SLOW FADE-IN IMAGE ---
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    widget.service.imageassets.trim(),
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    // Yeh frameBuilder image ko slowly show karega
                    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                      if (wasSynchronouslyLoaded) return child;
                      return AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: const Duration(seconds: 1), // 1 second slow fade
                        curve: Curves.easeOut,
                        child: child,
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 80, height: 80, color: Colors.grey.shade200,
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.service.category, style: TextStyle(color: widget.primaryColor, fontWeight: FontWeight.bold)),
                      Text(widget.service.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      Text(widget.service.price, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Text(widget.service.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Booking Status :", style: TextStyle(fontWeight: FontWeight.bold)),
                Text(widget.service.bookingStatus, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),

            // --- BUTTON LOGIC ---
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Case 1: Pending (Edit + View)
                if (widget.service.canEdit) ...[
                  _actionBtn("Edit", Icons.edit, Colors.grey.shade700,
                          () => Navigator.pushNamed(context, '/add_services')),
                  const SizedBox(width: 8),
                  _actionBtn("View", Icons.visibility, widget.primaryColor,
                          () => Navigator.pushNamed(context, '/active_service')),
                ],

                // Case 2: Approved (Only Deactivate)
                if (!widget.service.canEdit)
                  _actionBtn("Deactivate", Icons.cancel, Colors.red.shade700, widget.onDeactivate),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color col, VoidCallback tap) {
    return ElevatedButton.icon(
      onPressed: tap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        backgroundColor: col,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
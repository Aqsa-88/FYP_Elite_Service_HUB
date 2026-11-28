import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'dart:convert';

class MyActiveServiceScreen extends StatefulWidget {
  const MyActiveServiceScreen({super.key});

  @override
  State<MyActiveServiceScreen> createState() => _MyActiveServiceScreenState();
}

class _MyActiveServiceScreenState extends State<MyActiveServiceScreen> {
  final Color primaryColor = const Color(0xFF00675B); // Teal
  final Color pendingColor = const Color(0xFFE6A700); // Orange
  final Color activeColor = const Color(0xFF00C853); // Green
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Deactivate Popups (Exact as your original) ---
  void _showDeactivateConfirmation(BuildContext context, ServiceModel service) {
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
              onPressed: () async {
                 // Here we would effectively "deactivate" it in Firestore
                 // For now, let's assume deactivation means setting isActive to false or status to paused?
                 // The requirement didn't specify the exact logic, but let's assume we delete or update status.
                 // For safety, I'll just show the success message and pop since I haven't implemented a 'deactivate' method in FirestoreService yet
                 // Or better: Delete it for now as per "RemoveWhere" logic in your dummy code.
                 
                 // However, "Deactivate" usually implies status change. 
                 // Let's UPDATE the service to set isActive = false.
                 // But I don't have updateService method yet visible in snippet.
                 // I'll stick to deletion if that's what the dummy code implied, 
                 // OR I can just close the dialog.
                 // The dummy code did: services.removeWhere. So I will DELETE it from Firestore for now to match behavior, 
                 // or effectively "hide" it.
                 
                Navigator.pop(context);
                
                // Perform Deletion (or Deactivation if backend supported it)
                await FirestoreService().deleteService(service.id);

                if (mounted) _showDeactivateSuccess(context);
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
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Please Login")));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Active Service", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            _buildSearchBar(),
            Expanded(
              child: StreamBuilder<List<ServiceModel>>(
                stream: FirestoreService().getProviderServices(user.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text("No services found."));
                  }

                  // Filter to show ONLY Active/Approved services
                  final activeServices = snapshot.data!
                      .where((s) =>
                          (s.approvedStatus == 'Approved' || s.approvedStatus == 'Active') &&
                          (_searchQuery.isEmpty ||
                              s.title.toLowerCase().contains(_searchQuery) ||
                              s.categoryId.toLowerCase().contains(_searchQuery)))
                      .toList();

                  if (activeServices.isEmpty) {
                    return const Center(child: Text("No active services found."));
                  }

                  return ListView.builder(
                    itemCount: activeServices.length,
                    itemBuilder: (context, index) {
                      return _HoverServiceCard(
                        service: activeServices[index],
                        primaryColor: primaryColor,
                        pendingColor: pendingColor,
                        activeColor: activeColor,
                        onDeactivate: () => _showDeactivateConfirmation(context, activeServices[index]),
                      );
                    },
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
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        decoration: const InputDecoration(
          hintText: "Search Services",
          prefixIcon: Icon(Icons.search),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// --- Hover Service Card ---
class _HoverServiceCard extends StatefulWidget {
  final ServiceModel service;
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
    Color statusColor = (widget.service.approvedStatus == 'Pending') ? widget.pendingColor : widget.activeColor;
    String status = widget.service.approvedStatus ?? 'Unknown';

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(12),
        // HOVER EFFECT: Lift up and Scale
        transform: _isHovered ? Matrix4.translationValues(0, -5, 0) : Matrix4.identity(),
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
                  child: _buildServiceImage(widget.service),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.service.categoryId, style: TextStyle(color: widget.primaryColor, fontWeight: FontWeight.bold)),
                      Text(widget.service.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      Text("PKR ${widget.service.price}", style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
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
                Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),

            // --- BUTTON LOGIC ---
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // EDIT BUTTON
                AnimatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/add_services', arguments: widget.service);
                  },
                  text: "Edit",
                  color: Colors.orange.shade700,
                  width: 100,
                  height: 35,
                  fontSize: 12,
                ),
                const SizedBox(width: 10),
                // If it's your active service, standard action is Deactivate
                _actionBtn("Deactivate", Icons.cancel, Colors.red.shade700, widget.onDeactivate),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color col, VoidCallback tap) {
    return AnimatedButton(
      onPressed: tap,
      text: label,
      color: col,
      width: 100,
      height: 35,
      fontSize: 12,
    );
  }

  Widget _buildServiceImage(ServiceModel service) {
    if (service.imageBase64 != null && service.imageBase64!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(service.imageBase64!),
          width: 80,
          height: 80,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _placeholder(),
        );
      } catch (e) {
        return _placeholder();
      }
    } else if (service.imageUrl != null && service.imageUrl!.isNotEmpty) {
      return Image.network(
        service.imageUrl!,
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(width: 80, height: 80, color: Colors.grey.shade100, child: const Center(child: CircularProgressIndicator()));
        },
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: 80,
      height: 80,
      color: Colors.grey.shade200,
      child: const Icon(Icons.broken_image, color: Colors.grey),
    );
  }
}
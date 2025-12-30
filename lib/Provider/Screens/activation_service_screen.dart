import 'package:flutter/material.dart';

class ServiceInfo {
  final String serviceName;
  final String providerName;
  final String price;
  final String status;
  final String location;
  final String requestDate;

  const ServiceInfo({
    required this.serviceName,
    required this.providerName,
    required this.price,
    required this.status,
    required this.location,
    required this.requestDate,
  });
}

class ActivationServiceScreen extends StatelessWidget {
  const ActivationServiceScreen({super.key});

  final Color primaryColor = const Color(0xFF008080); // Teal
  final Color lightGreenBg = const Color(0xFFE0F2F1);

  @override
  Widget build(BuildContext context) {
    const ServiceInfo serviceData = ServiceInfo(
      serviceName: "Spacious Family house",
      providerName: "Ahmad",
      price: "PKR 75000/month",
      status: "Inactive",
      location: "Lahore",
      requestDate: "Date: 20 June 2025",
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Activation Service",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // --- Activation Alert with Hover ---
            _HoverWrapper(
              child: _buildActivationAlertCard(),
            ),
            const SizedBox(height: 20),

            // --- Service Info Details with Hover & Edit ---
            _HoverWrapper(
              child: _buildServiceDetailsCard(context, serviceData),
            ),
            const SizedBox(height: 40),

            ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Request sent to Admin!")),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 5,
              ),
              child: const Text("Request Admin Permission",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 20),

            Center(
              child: Text(
                "Your Request Has been send to admin\nPlease Wait.....",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivationAlertCard() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Activation Service",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(height: 10),
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: lightGreenBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: primaryColor, width: 1.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: primaryColor, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "This service is not yet active. Admin approval and commission payment are required.",
                    style: TextStyle(color: const Color(0xFF006666), fontSize: 14, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceDetailsCard(BuildContext context, ServiceInfo data) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Service Info:",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),

              // --- Teal Edit Button ---
              TextButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/add_services'),
                icon: Icon(Icons.edit, size: 18, color: primaryColor),
                label: Text("Edit", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  backgroundColor: primaryColor.withOpacity(0.1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          _buildDetailRow("Service Name:", data.serviceName),
          _buildDetailRow("Provider:", data.providerName),
          _buildDetailRow("Price:", data.price),
          _buildDetailRow("Status:", data.status),
          _buildDetailRow("Location:", data.location, icon: Icons.location_on),
          _buildDetailRow("Request:", data.requestDate),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black87))),
          const Text(": "),
          Expanded(
            child: Row(
              children: [
                if (icon != null) Icon(icon, size: 16, color: primaryColor),
                if (icon != null) const SizedBox(width: 4),
                Text(value, style: const TextStyle(color: Colors.black)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Smooth Hover Animation Wrapper ---
class _HoverWrapper extends StatefulWidget {
  final Widget child;
  const _HoverWrapper({required this.child});

  @override
  State<_HoverWrapper> createState() => _HoverWrapperState();
}

class _HoverWrapperState extends State<_HoverWrapper> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        // Scale 1.02x aur thoda lift
        transform: _isHovered
            ? (Matrix4.identity()..scale(1.02)..translate(0, -3))
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: _isHovered ? Colors.black12 : Colors.black.withOpacity(0.05),
              blurRadius: _isHovered ? 12 : 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}
import 'package:flutter/material.dart';

// Dummy Service Info Model for display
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
  const ActivationServiceScreen({Key? key}) : super(key: key);

  // --- Dummy Data ---
  final ServiceInfo serviceData = const ServiceInfo(
    serviceName: "Spacious Family house",
    providerName: "Ahmad",
    price: "PKR 75000/month",
    status: "Inactive", // Reflecting the "not yet active" state
    location: "Lahore",
    requestDate: "Date: 20 June 2025",
  );

  final Color primaryColor = const Color(0xFF008080); // Teal color
  final Color lightGreenBg = const Color(0xFFE0F2F1); // Light background for the alert box

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Activation Service",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Activation Service Alert Card ---
            _buildActivationAlertCard(),
            const SizedBox(height: 20),

            // --- Service Info Details Card ---
            _buildServiceDetailsCard(),
            const SizedBox(height: 40),

            // --- Request Button ---
            Center(
              child: ElevatedButton(
                onPressed: () {
                  // Action to send request to admin
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Request sent to Admin! Waiting for approval.")),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50), // Full width button
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 5,
                ),
                child: const Text(
                  "Request Admin Permission",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // --- Pending Request Message ---
            Center(
              child: Text(
                "Your Request Has been send to admin\nPlease Wait.....",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Activation Alert Widget ---
  Widget _buildActivationAlertCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const Text(
              "Activation Service",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 10),

            // Alert Box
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
                      "This service is not yet active. Before this service can be booked, admin approval is required and the provider must pay the activation commission.",
                      style: TextStyle(
                        color: const Color(0xFF006666),

                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Service Details Widget ---
  Widget _buildServiceDetailsCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Service Info:",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 20),

            // Details List
            _buildDetailRow("Service Name:", serviceData.serviceName),
            _buildDetailRow("Provider:", serviceData.providerName),
            _buildDetailRow("Price:", serviceData.price),
            _buildDetailRow("Status:", serviceData.status),
            _buildDetailRow("Location:", serviceData.location, icon: Icons.location_on),
            _buildDetailRow("Request:", serviceData.requestDate),
          ],
        ),
      ),
    );
  }

  // --- Helper Row for Service Details ---
  Widget _buildDetailRow(String label, String value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120, // Fixed width for the label column
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black87),
            ),
          ),
          const Text(": ", style: TextStyle(fontWeight: FontWeight.w500)),
          Expanded(
            child: Row(
              children: [
                if (icon != null) Icon(icon, size: 16, color: primaryColor),
                if (icon != null) const SizedBox(width: 4),
                Text(
                  value,
                  style: const TextStyle(color: Colors.black),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';

// Payment Info Model for display
class PaymentInfo {
  final String serviceName;
  final String total;
  final String featured;
  final String boosted;
  final String status;
  final String requestDate;

  const PaymentInfo({
    required this.serviceName,
    required this.total,
    required this.featured,
    required this.boosted,
    required this.status,
    required this.requestDate,
  });
}

class PaymentConfirmationScreen extends StatelessWidget {
  const PaymentConfirmationScreen({Key? key}) : super(key: key);

  // --- Theme Colors ---
  final Color primaryColor = const Color(0xFF008080); // Teal

  // --- Dummy Data ---
  final PaymentInfo paymentData = const PaymentInfo(
    serviceName: "Spacious Family House",
    total: "PKR 1500",
    featured: "PKR 500",
    boosted: "PKR 1000",
    status: "Inactive",
    requestDate: "Date: 20 June 2025",
  );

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
        title: const Text("Payment Confirmation",style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.black)),
      ),   
      
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- Instruction Text Card ---
                  _buildInstructionCard(),
                  const SizedBox(height: 20),

                  // --- Service Info Details Card ---
                  _buildServiceDetailsCard(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // --- Action Buttons ---
          _buildActionButtons(context),
        ],
      ),
    );
  }

  // --- Instruction Card Widget ---
  Widget _buildInstructionCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          "To active this services and make it visible to visible to User, Please Pay the commission below.",
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade800,
            height: 1.5,
          ),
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
              "Service info:",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 20, color: Colors.transparent),

            // Details List
            _buildDetailRow("Service Name:", paymentData.serviceName),
            const Divider(height: 10, thickness: 1, color: Colors.grey),
            _buildDetailRow("Total:", paymentData.total, isTotal: true),
            _buildDetailRow("Featured:", paymentData.featured, isSub: true),
            _buildDetailRow("Boosted:", paymentData.boosted, isSub: true),
            const Divider(height: 10, thickness: 1, color: Colors.grey),
            _buildDetailRow("Status:", paymentData.status),
            _buildDetailRow("Request:", paymentData.requestDate),
          ],
        ),
      ),
    );
  }

  // --- Helper Row for Service Details ---
  Widget _buildDetailRow(String label, String value, {bool isTotal = false, bool isSub = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100, // Fixed width for the label column
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
                color: isTotal ? primaryColor : Colors.black87,
                fontSize: isSub ? 13 : 14,
              ),
            ),
          ),
          const Text(": ", style: TextStyle(fontWeight: FontWeight.w500)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isTotal ? primaryColor : Colors.black,
                fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
                fontSize: isSub ? 13 : 14,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  // --- Action Buttons Widget ---
  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // Pay & Activate Ad Button
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                // Action to proceed with payment and activation
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Proceeding to Payment Gateway...")),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 5,
              ),
              child: const Text(
                "Pay & Activate Ad",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 15),

          // Cancel Button
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                // Action to cancel payment and go back
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: primaryColor,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: primaryColor, width: 2),
                ),
                elevation: 0,
              ),
              child: const Text(
                "Cancel",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
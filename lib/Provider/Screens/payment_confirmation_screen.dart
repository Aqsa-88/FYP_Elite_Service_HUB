import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/constants/app_categories.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';

class PaymentConfirmationScreen extends StatelessWidget {
  final ServiceModel? service;
  const PaymentConfirmationScreen({super.key, this.service});

  final Color primaryColor = const Color(0xFF00675B);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please Login")));
    }

    final argService = service ?? (ModalRoute.of(context)?.settings.arguments as ServiceModel?);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Payment Confirmation",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black),
        ),
      ),
      body: StreamBuilder<List<ServiceModel>>(
        stream: FirestoreService().getProviderServices(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && argService == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final services = snapshot.data ?? [];
          final target = argService ?? (services.isNotEmpty ? services.first : null);

          if (target == null) {
            return const Center(child: Text("No provider service found to confirm payment."));
          }

          final defaultBoost = AppCategories.boostOptions.first;
          final dateStr = target.createdDate != null
              ? DateFormat('dd MMM yyyy').format(target.createdDate!)
              : DateFormat('dd MMM yyyy').format(DateTime.now());

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInstructionCard(),
                      const SizedBox(height: 20),
                      _buildServiceDetailsCard(target, defaultBoost, dateStr),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
              _buildActionButtons(context, target, defaultBoost),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInstructionCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          "Review the boost summary below to promote your service in Customer search listings.",
          style: TextStyle(fontSize: 15, color: Colors.grey.shade800, height: 1.5),
        ),
      ),
    );
  }

  Widget _buildServiceDetailsCard(ServiceModel target, Map<String, dynamic> plan, String dateStr) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Service Info:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(height: 20, color: Colors.transparent),
            _buildDetailRow("Service Name:", target.title),
            _buildDetailRow("Price:", "PKR ${target.price}", isSub: true),
            const Divider(height: 10, thickness: 1, color: Colors.grey),
            _buildDetailRow("Boost Plan:", plan['label'].toString(), isSub: true),
            _buildDetailRow("Total Fee:", "PKR ${plan['price']}", isTotal: true),
            const Divider(height: 10, thickness: 1, color: Colors.grey),
            _buildDetailRow("Status:", target.approvedStatus ?? 'Pending'),
            _buildDetailRow("Created:", dateStr),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isTotal = false, bool isSub = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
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

  Widget _buildActionButtons(BuildContext context, ServiceModel target, Map<String, dynamic> plan) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: AnimatedButton(
              onPressed: () async {
                await FirestoreService().activateServiceBoost(
                  serviceId: target.id,
                  serviceTitle: target.title,
                  days: plan['days'] as int,
                  amount: plan['price'] as int,
                  paymentMethod: 'Card',
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Ad payment recorded!"), backgroundColor: Colors.green),
                  );
                  Navigator.pushReplacementNamed(context, '/activation_ads', arguments: target);
                }
              },
              text: "Pay & Activate Ad",
              color: primaryColor,
              height: 44,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: primaryColor,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: primaryColor, width: 1.5),
                ),
                elevation: 0,
              ),
              child: const Text("Cancel", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

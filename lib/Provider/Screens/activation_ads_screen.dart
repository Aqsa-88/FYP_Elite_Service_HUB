import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';

// Payment Info Model (reused from payment_confirmation_screen)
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

// Payment Method Enum
enum PaymentMethod { debitCard, creditCard, payPal, jazzCash }

class ActivationAdsScreen extends StatefulWidget {
  // Use a parameter to determine if the payment is complete (showing the right screen state)
  final bool isPaymentComplete;

  const ActivationAdsScreen({Key? key, this.isPaymentComplete = false}) : super(key: key);

  @override
  State<ActivationAdsScreen> createState() => _ActivationAdsScreenState();
}

class _ActivationAdsScreenState extends State<ActivationAdsScreen> {
  // --- Theme Colors ---
  final Color primaryColor = const Color(0xFF00675B); // Teal
  final Color alertColor = const Color(0xFFE6A700); // Orange/Yellow for Alert
  final Color errorColor = Colors.red;

  // --- State Variables ---
  PaymentMethod? _selectedMethod = PaymentMethod.debitCard;
  bool _showPaymentFailed = false;
  late bool _isComplete; // Determines which layout to show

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
  void initState() {
    super.initState();
    _isComplete = widget.isPaymentComplete;
  }

  // --- Helper Row for Service Details (Copied from previous file for consistency) ---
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

  // --- Service Info Details Card ---
  Widget _buildServiceDetailsCard(String subtitle) {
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
            const Divider(height: 10, color: Colors.transparent),

            // Instruction Text
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
            const Divider(height: 20, color: Colors.transparent),

            // Details List
            _buildDetailRow("Service Info:", paymentData.serviceName),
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

  // --- Payment Method Selector (Left Screen Content) ---
  Widget _buildPaymentSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const Text(
          "Select Payment Method",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),

        // Payment Options Grid (2 columns)
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          childAspectRatio: 2.5, // Adjust size ratio
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildPaymentOption(PaymentMethod.debitCard, Icons.credit_card, "Debit Card"),
            _buildPaymentOption(PaymentMethod.creditCard, Icons.credit_card, "Credit Card"),
            _buildPaymentOption(PaymentMethod.payPal, Icons.payment, "PayPal"),
            _buildPaymentOption(PaymentMethod.jazzCash, Icons.money, "JazzCash"),
          ],
        ),
      ],
    );
  }

  // --- Single Payment Option Widget ---
  Widget _buildPaymentOption(PaymentMethod method, IconData icon, String title) {
    bool isSelected = _selectedMethod == method;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMethod = method;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.grey.shade300,
            width: 1.5,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: primaryColor.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ] : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? primaryColor : Colors.black87),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: TextStyle(color: isSelected ? primaryColor : Colors.black87, fontWeight: FontWeight.w600)),
            ),
            Radio<PaymentMethod>(
              value: method,
              groupValue: _selectedMethod,
              onChanged: (PaymentMethod? newValue) {
                setState(() {
                  _selectedMethod = newValue;
                });
              },
              activeColor: primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  // --- Left Screen Layout (Payment Form) ---
  Widget _buildLeftLayout(BuildContext context) {
    return Column(
      children: [
        if (_showPaymentFailed)
          _buildPaymentFailedMessage(),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Alert Box
                _buildAlertBox(
                  "This service is Currently Inactive\nTo make it Live and visible to User, Please pay the boosted activation to admin.",
                  icon: Icons.warning_amber_rounded,
                  color: alertColor,
                ),
                const SizedBox(height: 20),

                // Service Info
                _buildServiceDetailsCard(
                  "To active this services and make it visible to visible to User, Please Pay the Boosted below.",
                ),

                // Payment Method Selector
                _buildPaymentSelector(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),

        // Action Buttons
        _buildActionButtons(context),
      ],
    );
  }

  // --- Right Screen Layout (Payment Complete) ---
  Widget _buildRightLayout(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 50),
                Icon(Icons.check_circle_outline, color: primaryColor, size: 100),
                const SizedBox(height: 20),
                const Text(
                  "Payment Successful!",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "Your service has been successfully activated and is now live and visible to all users.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 40),

                // Service Info (using the same details card but adjusting subtitle)
                _buildServiceDetailsCard(
                  "The payment has been processed successfully. Your service is now Active.",
                ),
              ],
            ),
          ),
        ),

        // Go Back Button
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: ElevatedButton(
                onPressed: () {
                  // Action to go back to Home/Dashboard
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
                child: const Text(
                  "Go Back to Home Screen",
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- Alert Box Widget (Reusable) ---
  Widget _buildAlertBox(String text, {required IconData icon, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.7), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.black87,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Payment Failed Message (Top of Left Screen) ---
  Widget _buildPaymentFailedMessage() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: errorColor.withOpacity(0.1),
        border: Border(bottom: BorderSide(color: errorColor.withOpacity(0.3))),
      ),
      child: Row(
        children: [
          Icon(Icons.cancel, color: errorColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Failed: Payment failed. Please try again later.",
              style: TextStyle(color: errorColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // --- Action Buttons Widget (Bottom of Left Screen) ---
  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // Pay & Activate Ad Button: Standardized Animated Button
          Expanded(
            child: AnimatedButton(
              onPressed: () async {
                if (_selectedMethod == null) {
                  setState(() => _showPaymentFailed = true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Please select a payment method.")),
                  );
                  return;
                }
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await FirestoreService().saveTransaction(TransactionModel(
                    id: '',
                    title: 'Ad Activation: ${paymentData.serviceName}',
                    amount: paymentData.total.replaceAll('PKR ', ''),
                    timestamp: DateTime.now(),
                    status: 'Completed',
                    userId: user.uid,
                    providerId: user.uid,
                  ));
                }
                if (mounted) {
                  setState(() {
                    _isComplete = true;
                    _showPaymentFailed = false;
                  });
                }
              },
              text: "Pay & Activate Ad",
              color: primaryColor,
              height: 44,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 12),

          // Cancel Button: Retains original style with theme primaryColor
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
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
              child: const Text(
                "Cancel",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Activation Ad's",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: true,
      ),
      body: _isComplete ? _buildRightLayout(context) : _buildLeftLayout(context),
    );
  }
}
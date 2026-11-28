import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/constants/app_categories.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';

enum PaymentMethod { debitCard, creditCard, payPal, jazzCash }

class ActivationAdsScreen extends StatefulWidget {
  final bool isPaymentComplete;
  final ServiceModel? service;

  const ActivationAdsScreen({
    super.key,
    this.isPaymentComplete = false,
    this.service,
  });

  @override
  State<ActivationAdsScreen> createState() => _ActivationAdsScreenState();
}

class _ActivationAdsScreenState extends State<ActivationAdsScreen> {
  final Color primaryColor = const Color(0xFF00675B);
  final Color alertColor = const Color(0xFFE6A700);
  final Color errorColor = Colors.red;
  final FirestoreService _firestoreService = FirestoreService();

  PaymentMethod? _selectedMethod = PaymentMethod.debitCard;
  bool _showPaymentFailed = false;
  bool _isProcessing = false;
  late bool _isComplete;
  int _selectedPlanIdx = 0;
  ServiceModel? _selectedService;

  @override
  void initState() {
    super.initState();
    _isComplete = widget.isPaymentComplete;
    _selectedService = widget.service;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_selectedService == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is ServiceModel) {
        _selectedService = args;
      }
    }
  }

  String _methodLabel(PaymentMethod? m) {
    switch (m) {
      case PaymentMethod.debitCard:
        return 'Debit Card';
      case PaymentMethod.creditCard:
        return 'Credit Card';
      case PaymentMethod.payPal:
        return 'PayPal';
      case PaymentMethod.jazzCash:
        return 'JazzCash';
      default:
        return 'Card';
    }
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

  Widget _buildServiceDetailsCard(ServiceModel service, String subtitle) {
    final plan = AppCategories.boostOptions[_selectedPlanIdx];
    final planPrice = plan['price'] as int;
    final dateStr = service.createdDate != null
        ? DateFormat('dd MMM yyyy').format(service.createdDate!)
        : DateFormat('dd MMM yyyy').format(DateTime.now());

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Service Info:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(height: 10, color: Colors.transparent),
            Text(subtitle, style: TextStyle(fontSize: 14, color: Colors.grey.shade700, height: 1.4)),
            const Divider(height: 20, color: Colors.transparent),
            _buildDetailRow("Service:", service.title),
            _buildDetailRow("Category:", service.categoryId, isSub: true),
            const Divider(height: 10, thickness: 1, color: Colors.grey),
            _buildDetailRow("Boost Plan:", "${plan['label']}", isSub: true),
            _buildDetailRow("Total:", "PKR $planPrice", isTotal: true),
            const Divider(height: 10, thickness: 1, color: Colors.grey),
            _buildDetailRow("Approval:", service.approvedStatus ?? 'Pending'),
            _buildDetailRow("Featured:", service.isFeatured ? 'Yes (${service.boostDays}d)' : 'Standard'),
            _buildDetailRow("Created:", dateStr),
          ],
        ),
      ),
    );
  }

  Widget _buildBoostPlanSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const Text("Select Boost Duration", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...List.generate(AppCategories.boostOptions.length, (i) {
          final opt = AppCategories.boostOptions[i];
          final isSelected = _selectedPlanIdx == i;
          return Card(
            elevation: isSelected ? 3 : 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: isSelected ? primaryColor : Colors.grey.shade300),
            ),
            child: RadioListTile<int>(
              value: i,
              groupValue: _selectedPlanIdx,
              activeColor: primaryColor,
              onChanged: (val) => setState(() => _selectedPlanIdx = val ?? 0),
              title: Text(opt['label'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
              secondary: Text(
                "PKR ${opt['price']}",
                style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPaymentSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        const Text("Select Payment Method", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          childAspectRatio: 2.5,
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

  Widget _buildPaymentOption(PaymentMethod method, IconData icon, String title) {
    final isSelected = _selectedMethod == method;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = method),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.grey.shade300,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? primaryColor : Colors.black87),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: isSelected ? primaryColor : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Radio<PaymentMethod>(
              value: method,
              groupValue: _selectedMethod,
              onChanged: (val) => setState(() => _selectedMethod = val),
              activeColor: primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftLayout(BuildContext context, List<ServiceModel> providerServices) {
    final activeService = _selectedService ?? (providerServices.isNotEmpty ? providerServices.first : null);

    if (activeService == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.campaign_outlined, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              const Text(
                "Add a service first to boost or promote it.",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              AnimatedButton(
                onPressed: () => Navigator.pushNamed(context, '/add_services'),
                text: "Add Service",
                color: primaryColor,
                width: 180,
                height: 44,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (_showPaymentFailed) _buildPaymentFailedMessage(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (providerServices.length > 1) ...[
                  const Text("Select Service", style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: activeService.id,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: providerServices
                        .map((s) => DropdownMenuItem(value: s.id, child: Text(s.title)))
                        .toList(),
                    onChanged: (id) {
                      if (id != null) {
                        setState(() {
                          _selectedService = providerServices.firstWhere((s) => s.id == id);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                _buildAlertBox(
                  activeService.isFeatured
                      ? "This listing is currently Featured (${activeService.boostDays} days). You can extend its boost below."
                      : "Promote your listing with a Featured badge to stand out in Customer search results.",
                  icon: Icons.campaign,
                  color: alertColor,
                ),
                const SizedBox(height: 16),
                _buildServiceDetailsCard(
                  activeService,
                  "Review your service details and choose an ad boost package below.",
                ),
                _buildBoostPlanSelector(),
                _buildPaymentSelector(),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
        _buildActionButtons(context, activeService),
      ],
    );
  }

  Widget _buildRightLayout(BuildContext context, ServiceModel? activeService) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Icon(Icons.check_circle_outline, color: primaryColor, size: 100),
                const SizedBox(height: 20),
                const Text(
                  "Ad Boost Activated!",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 10),
                Text(
                  "Your featured ad boost has been saved and Admin has been notified.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 30),
                if (activeService != null)
                  _buildServiceDetailsCard(
                    activeService,
                    "Boost transaction recorded successfully.",
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("Go Back", style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlertBox(String text, {required IconData icon, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.4))),
        ],
      ),
    );
  }

  Widget _buildPaymentFailedMessage() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: errorColor.withValues(alpha: 0.1),
        border: Border(bottom: BorderSide(color: errorColor.withValues(alpha: 0.3))),
      ),
      child: Row(
        children: [
          Icon(Icons.cancel, color: errorColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Please select a payment method and try again.",
              style: TextStyle(color: errorColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ServiceModel activeService) {
    final plan = AppCategories.boostOptions[_selectedPlanIdx];
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: AnimatedButton(
              onPressed: _isProcessing
                  ? () {}
                  : () async {
                      if (_selectedMethod == null) {
                        setState(() => _showPaymentFailed = true);
                        return;
                      }
                      setState(() => _isProcessing = true);
                      try {
                        await _firestoreService.activateServiceBoost(
                          serviceId: activeService.id,
                          serviceTitle: activeService.title,
                          days: plan['days'] as int,
                          amount: plan['price'] as int,
                          paymentMethod: _methodLabel(_selectedMethod),
                        );
                        if (mounted) {
                          setState(() {
                            _isProcessing = false;
                            _isComplete = true;
                            _showPaymentFailed = false;
                          });
                        }
                      } catch (e) {
                        if (mounted) {
                          setState(() {
                            _isProcessing = false;
                            _showPaymentFailed = true;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Error activating boost: $e"), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
              text: _isProcessing ? "Activating..." : "Pay & Activate Ad",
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please Login")));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Boost & Ad Activation", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: StreamBuilder<List<ServiceModel>>(
        stream: _firestoreService.getProviderServices(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _selectedService == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final services = snapshot.data ?? [];
          final activeService = _selectedService ?? (services.isNotEmpty ? services.first : null);
          return _isComplete
              ? _buildRightLayout(context, activeService)
              : _buildLeftLayout(context, services);
        },
      ),
    );
  }
}

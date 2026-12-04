import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/constants/app_categories.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/validators.dart';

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
  bool _argsParsed = false;

  final _holderNameCtrl = TextEditingController();
  final _cardNumCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
  final _jazzCashCtrl = TextEditingController();
  final _paypalEmailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isComplete = widget.isPaymentComplete;
    _selectedService = widget.service;
  }

  @override
  void dispose() {
    _holderNameCtrl.dispose();
    _cardNumCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    _jazzCashCtrl.dispose();
    _paypalEmailCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argsParsed) {
      _argsParsed = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is ServiceModel) {
        _selectedService ??= args;
      } else if (args is Map<String, dynamic>) {
        if (_selectedService == null && args['service'] is ServiceModel) {
          _selectedService = args['service'] as ServiceModel;
        }
        final days = args['boostDays'];
        if (days is int) {
          final idx = AppCategories.boostOptions.indexWhere((o) => o['days'] == days);
          if (idx >= 0) _selectedPlanIdx = idx;
        }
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
                color: isTotal ? primaryColor : AppTheme.textColor(context),
                fontSize: isSub ? 13 : 14,
              ),
            ),
          ),
          const Text(": ", style: TextStyle(fontWeight: FontWeight.w500)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isTotal ? primaryColor : AppTheme.textColor(context),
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
            const Text("Service Info:", style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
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
            _buildDetailRow(
              "Featured:",
              service.hasActiveBoost
                  ? 'Yes (${service.boostDays}d)'
                  : (service.isFeatured ? 'Expired' : 'Standard'),
            ),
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
        const SizedBox(height: 16),
        const Text("Select Boost Duration", style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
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
              title: Text(opt['label'].toString(), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              secondary: Text(
                "PKR ${opt['price']}",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryColor),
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
        const SizedBox(height: 16),
        const Text("Select Payment Method", style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          childAspectRatio: 2.4,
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
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor.withValues(alpha: 0.14) : AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? primaryColor : AppTheme.borderColor(context),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isSelected ? primaryColor : AppTheme.textColor(context)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isSelected ? primaryColor : AppTheme.textColor(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Radio<PaymentMethod>(
              value: method,
              groupValue: _selectedMethod,
              visualDensity: VisualDensity.compact,
              onChanged: (val) => setState(() => _selectedMethod = val),
              activeColor: primaryColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftLayout(BuildContext context, List<ServiceModel> providerServices) {
    final selectedId = _selectedService?.id;
    ServiceModel? activeService;
    if (selectedId != null) {
      for (final s in providerServices) {
        if (s.id == selectedId) {
          activeService = s;
          break;
        }
      }
    }
    activeService ??= providerServices.isNotEmpty ? providerServices.first : _selectedService;
    final dropdownValue = (activeService != null && providerServices.any((s) => s.id == activeService!.id))
        ? activeService.id
        : (providerServices.isNotEmpty ? providerServices.first.id : null);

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
                color: AppColors.primary,
                width: 180,
                height: 44,
              ),
            ],
          ),
        ),
      );
    }

    final statusLower = (activeService.approvedStatus ?? '').trim().toLowerCase();
    final isApproved = activeService.isActive && (statusLower == 'approved' || statusLower == 'active');

    return Column(
      children: [
        if (_showPaymentFailed) _buildPaymentFailedMessage(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (providerServices.length > 1 && dropdownValue != null) ...[
                  const Text("Select Service", style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: ValueKey('ads_svc_${dropdownValue}_${providerServices.length}'),
                    initialValue: dropdownValue,
                    isExpanded: true,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: providerServices
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      if (id != null) {
                        setState(() {
                          _selectedService = providerServices.firstWhere((s) => s.id == id);
                          final req = _selectedService!.requestedBoostDays;
                          if (req > 0) {
                            final idx = AppCategories.boostOptions.indexWhere((o) => o['days'] == req);
                            if (idx >= 0) _selectedPlanIdx = idx;
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                _buildAlertBox(
                  !isApproved
                      ? "Pending Admin Approval: '${activeService.title}' (${activeService.approvedStatus ?? 'Pending'}) must be approved by Admin before Ad Boost payment can be activated."
                      : (activeService.hasActiveBoost
                          ? "This listing is currently Featured (${activeService.boostDays} days). You can extend its boost below."
                          : (activeService.isFeatured
                              ? "Your previous boost has expired. Renew below to re-enable your Featured badge."
                              : "Your service is Approved! Choose an Ad Boost plan below to go Featured.")),
                  icon: isApproved ? Icons.campaign : Icons.hourglass_top_rounded,
                  color: isApproved ? AppColors.warning : AppColors.danger,
                ),
                const SizedBox(height: 16),
                _buildServiceDetailsCard(
                  activeService,
                  "Review your service details and choose an ad boost package below.",
                ),
                _buildBoostPlanSelector(),
                _buildPaymentSelector(),
                _buildPaymentCredentialsForm(),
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
                Icon(Icons.check_circle_outline, color: primaryColor, size: 78),
                const SizedBox(height: 16),
                Text(
                  "Ad Boost Activated!",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textColor(context)),
                ),
                const SizedBox(height: 8),
                Text(
                  "Your featured ad boost has been saved and Admin has been notified.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: AppTheme.mutedTextColor(context)),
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
          Expanded(child: Text(text, style: TextStyle(color: AppTheme.textColor(context), fontSize: 14, height: 1.4))),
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

  Widget _buildPaymentCredentialsForm() {
    if (_selectedMethod == PaymentMethod.debitCard || _selectedMethod == PaymentMethod.creditCard) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          TextField(
            controller: _holderNameCtrl,
            decoration: InputDecoration(
              labelText: 'Card Holder Name',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _cardNumCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Card Number',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _expiryCtrl,
                  decoration: InputDecoration(
                    labelText: 'MM/YY',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _cvvCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'CVV',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    } else if (_selectedMethod == PaymentMethod.jazzCash) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TextField(
          controller: _jazzCashCtrl,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'JazzCash Account (03XXXXXXXXX)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      );
    } else if (_selectedMethod == PaymentMethod.payPal) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TextField(
          controller: _paypalEmailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'PayPal Email Address',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  String? _validatePaymentInputs() {
    if (_selectedMethod == null) return 'Please select a payment method.';
    if (_selectedMethod == PaymentMethod.debitCard || _selectedMethod == PaymentMethod.creditCard) {
      if (_holderNameCtrl.text.trim().isEmpty) return 'Please enter card holder name.';
      if (!AppValidators.isValidCardNumber(_cardNumCtrl.text)) return 'Invalid card number (failed Luhn check).';
      if (!AppValidators.isValidExpiry(_expiryCtrl.text)) return 'Invalid or expired MM/YY card expiry.';
      if (!AppValidators.isValidCvv(_cvvCtrl.text)) return 'Please enter a valid 3 or 4 digit CVV.';
    } else if (_selectedMethod == PaymentMethod.jazzCash) {
      if (!AppValidators.isValidMobileWallet(_jazzCashCtrl.text)) {
        return 'Enter a valid 11-digit JazzCash number (03XXXXXXXXX).';
      }
    } else if (_selectedMethod == PaymentMethod.payPal) {
      if (!AppValidators.isValidEmail(_paypalEmailCtrl.text)) {
        return 'Please enter a valid PayPal email address.';
      }
    }
    return null;
  }

  Widget _buildActionButtons(BuildContext context, ServiceModel activeService) {
    final plan = AppCategories.boostOptions[_selectedPlanIdx];
    final statusLower = (activeService.approvedStatus ?? '').trim().toLowerCase();
    final isApproved = activeService.isActive && (statusLower == 'approved' || statusLower == 'active');

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: AnimatedButton(
              onPressed: (_isProcessing || !isApproved)
                  ? null
                  : () async {
                      final validationError = _validatePaymentInputs();
                      if (validationError != null) {
                        setState(() => _showPaymentFailed = true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(validationError), backgroundColor: Colors.red),
                        );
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
              text: !isApproved
                  ? "Awaiting Approval"
                  : (_isProcessing ? "Activating..." : "Pay & Activate Ad"),
              color: AppColors.primary,
              height: 44,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.surfaceColor(context),
                foregroundColor: AppTheme.accentColor(context),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: AppTheme.accentColor(context), width: 1.5),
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
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: "Boost & Ad Activation"),
      body: StreamBuilder<List<ServiceModel>>(
        stream: _firestoreService.getProviderServices(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _selectedService == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final services = snapshot.data ?? [];
          final selectedId = _selectedService?.id;
          ServiceModel? activeService;
          if (selectedId != null) {
            for (final s in services) {
              if (s.id == selectedId) {
                activeService = s;
                break;
              }
            }
          }
          activeService ??= services.isNotEmpty ? services.first : _selectedService;
          return _isComplete
              ? _buildRightLayout(context, activeService)
              : _buildLeftLayout(context, services);
        },
      ),
    );
  }
}

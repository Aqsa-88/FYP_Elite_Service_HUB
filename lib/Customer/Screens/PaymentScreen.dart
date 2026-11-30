import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';
import '../../models/service_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import 'package:google_fonts/google_fonts.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({Key? key}) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String _selectedMethod = 'Debit Card';
  bool _isProcessing = false;

  // Controllers for Card & Wallet Details
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _holderNameController = TextEditingController();
  final _jazzCashPhoneController = TextEditingController();
  final _paypalEmailController = TextEditingController();

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _holderNameController.dispose();
    _jazzCashPhoneController.dispose();
    _paypalEmailController.dispose();
    super.dispose();
  }

  void _handlePayment(BuildContext context, String? bookingId, String title, String price, String? providerId) async {
    if (bookingId == null || bookingId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid booking reference. Please pay from Active Bookings.'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_selectedMethod == 'Debit Card' || _selectedMethod == 'Credit Card') {
      final holder = _holderNameController.text.trim();
      final cardRaw = _cardNumberController.text;
      final expiry = _expiryController.text.trim();
      final cvv = _cvvController.text.trim();

      if (holder.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter card holder name')),
        );
        return;
      }
      if (!AppValidators.isValidCardNumber(cardRaw)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid card number (failed Luhn check)')),
        );
        return;
      }
      if (!AppValidators.isValidExpiry(expiry)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Card is expired or invalid MM/YY format')),
        );
        return;
      }
      if (!AppValidators.isValidCvv(cvv)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid 3 or 4 digit CVV')),
        );
        return;
      }
    } else if (_selectedMethod == 'JazzCash') {
      if (!AppValidators.isValidMobileWallet(_jazzCashPhoneController.text)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid 11-digit JazzCash number (03XXXXXXXXX)')),
        );
        return;
      }
    } else if (_selectedMethod == 'PayPal') {
      if (!AppValidators.isValidEmail(_paypalEmailController.text)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid PayPal account email')),
        );
        return;
      }
    }

    setState(() => _isProcessing = true);

    try {
      await Future.delayed(const Duration(seconds: 1));
      await _firestoreService.completeBookingPayment(
        bookingId: bookingId,
        method: _selectedMethod,
      );

      if (mounted) {
        setState(() => _isProcessing = false);
        _showSuccessDialog(context, title: title, price: price, method: _selectedMethod);
      }
    } catch (e) {
      debugPrint("Error processing payment: $e");
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Payment failed: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showSuccessDialog(BuildContext context, {required String title, required String price, required String method}) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final gross = AppValidators.extractNumericPrice(price);
    final split = AppValidators.calculateCommissionSplit(gross);

    AppDialogs.showAnimated(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 54),
            ),
            const SizedBox(height: 14),
            Text("Payment Successful!", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text("Your booking is now Active.", textAlign: TextAlign.center, style: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Receipt Summary", style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  const Divider(height: 12),
                  Text("Service: $title", style: GoogleFonts.poppins(fontSize: 12)),
                  Text(
                    "Total Paid: PKR ${split.gross.toStringAsFixed(0)}",
                    style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                  Text(
                    "Platform Fee (10% Admin Wallet): PKR ${split.adminFee.toStringAsFixed(0)}",
                    style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                  Text(
                    "Provider Payout (90%): PKR ${split.providerNet.toStringAsFixed(0)}",
                    style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                  Text("Method: $method (Sandbox)", style: GoogleFonts.poppins(fontSize: 11.5)),
                  Text("Date: $nowStr", style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AnimatedButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Back to Active Bookings
              },
              text: "Done",
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments;
    
    String title = 'Service';
    String price = '0';
    String? providerId;
    String? bookingId;

    if (args is ServiceModel) {
      title = args.title;
      price = args.price;
      providerId = args.providerId;
    } else if (args is Map<String, dynamic>) {
      title = args['title']?.toString() ?? 'Service';
      price = args['price']?.toString() ?? '0';
      bookingId = args['bookingId']?.toString();
      providerId = args['providerId']?.toString();
    }

    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: AppTheme.buildAppBar(context, title: 'Payment Details'),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                
                // --- Booking Summary Card ---
                _buildSummaryCard(title, price, providerId),
                
                const SizedBox(height: 24),
                Text('Select Payment Method', style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),

                // --- Payment Methods Grid ---
                _buildPaymentMethods(),
                
                const SizedBox(height: 30),

                // --- Payment Input Form ---
                if (_selectedMethod == 'Debit Card' || _selectedMethod == 'Credit Card')
                  _buildCardForm()
                else if (_selectedMethod == 'JazzCash')
                  _buildTextField(
                    _jazzCashPhoneController,
                    'JazzCash Account (03XXXXXXXXX)',
                    Icons.phone_android,
                    keyboardType: TextInputType.phone,
                  )
                else if (_selectedMethod == 'PayPal')
                  _buildTextField(
                    _paypalEmailController,
                    'PayPal Email Address',
                    Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),

                const SizedBox(height: 40),

                AnimatedButton(
                  onPressed: _isProcessing ? null : () => _handlePayment(context, bookingId, title, price, providerId),
                  text: _isProcessing ? 'Processing...' : 'Pay ${AppValidators.formatPkr(price)}',
                  color: const Color(0xFF00675B),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF00675B)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, String price, String? providerId) {
    final gross = AppValidators.extractNumericPrice(price);
    final split = AppValidators.calculateCommissionSplit(gross);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.mintSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Service:', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Platform Fee (10%):', style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PKR ${split.adminFee.toStringAsFixed(0)} (Included)',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primaryDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('Provider Share (90%):', style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PKR ${split.providerNet.toStringAsFixed(0)}',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Text('Total Payable:', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  split.gross > 0 ? 'PKR ${split.gross.toStringAsFixed(0)}' : AppValidators.formatPkr(price),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethods() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildMethodChip('Debit Card', Icons.credit_card),
          _buildMethodChip('Credit Card', Icons.credit_card),
          _buildMethodChip('PayPal', Icons.account_balance_wallet),
          _buildMethodChip('JazzCash', Icons.wallet),
        ],
      ),
    );
  }

  Widget _buildMethodChip(String method, IconData icon) {
    bool isSelected = _selectedMethod == method;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = method),
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF00675B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? const Color(0xFF00675B) : Colors.grey[300]!),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.black, size: 20),
            const SizedBox(width: 8),
            Text(method, style: GoogleFonts.poppins(color: isSelected ? Colors.white : Colors.black, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildCardForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Card Information', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 15),
        _buildTextField(_holderNameController, 'Card Holder Name', Icons.person_outline),
        const SizedBox(height: 15),
        _buildTextField(_cardNumberController, 'Card Number', Icons.credit_card, keyboardType: TextInputType.number),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(child: _buildTextField(_expiryController, 'MM/YY', Icons.calendar_today, keyboardType: TextInputType.datetime)),
            const SizedBox(width: 15),
            Expanded(child: _buildTextField(_cvvController, 'CVV', Icons.lock_outline, keyboardType: TextInputType.number, obscureText: true)),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon, {TextInputType keyboardType = TextInputType.text, bool obscureText = false}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: GoogleFonts.poppins(),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(color: Colors.grey, fontSize: 14),
        prefixIcon: Icon(icon, color: const Color(0xFF00675B), size: 20),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }
}
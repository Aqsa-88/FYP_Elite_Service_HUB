import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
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
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 72),
            const SizedBox(height: 14),
            Text("Payment Successful!", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text("Your booking is now Active.", textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Receipt Summary", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 12.5)),
                  const Divider(height: 12),
                  Text("Service: $title", style: GoogleFonts.poppins(fontSize: 12)),
                  Text("Amount: PKR $price", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF00675B))),
                  Text("Method: $method (Sandbox)", style: GoogleFonts.poppins(fontSize: 12)),
                  Text("Date: $nowStr", style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade700)),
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
              color: const Color(0xFF00675B),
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Payment Details', style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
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
                
                const SizedBox(height: 30),
                Text('Select Payment Method', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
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
                  text: _isProcessing ? 'Processing...' : 'Pay Now $price',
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF00675B).withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00675B).withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Service:', style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: Colors.grey[700])),
              Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Payable Amount:', style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: Colors.grey[700])),
              Text(price, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF00675B), fontSize: 18)),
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
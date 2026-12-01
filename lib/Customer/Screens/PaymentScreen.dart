import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  String _selectedMethod = 'JazzCash';
  bool _isProcessing = false;

  // Controllers for Card Details
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _holderNameController = TextEditingController();

  // Controllers for Mobile Wallets (JazzCash & EasyPaisa)
  final _senderPhoneController = TextEditingController();
  final _walletTidController = TextEditingController();

  // Controllers for Bank Transfer / Raast
  final _bankSenderNameController = TextEditingController();
  final _bankTidController = TextEditingController();

  // Promo / Discount Voucher
  final _promoController = TextEditingController();
  double _discountAmount = 0.0;
  String _appliedPromo = '';
  String? _promoMessage;

  // Official Platform Payment Accounts
  static const String jazzCashAccount = '0300-8889999';
  static const String jazzCashTitle = 'Elite Services Hub (Admin)';

  static const String easyPaisaAccount = '0345-8889999';
  static const String easyPaisaTitle = 'Elite Services Hub (Admin)';

  static const String bankName = 'Meezan Bank Ltd';
  static const String bankTitle = 'Elite Services Hub (Pvt) Ltd';
  static const String bankIban = 'PK12MEZN0001008000123456';
  static const String bankRaast = '03008889999';

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _holderNameController.dispose();
    _senderPhoneController.dispose();
    _walletTidController.dispose();
    _bankSenderNameController.dispose();
    _bankTidController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handlePayment(
    BuildContext context,
    String? bookingId,
    String title,
    String price,
    String? providerId,
  ) async {
    if (bookingId == null || bookingId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid booking reference. Please pay from Active Bookings.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    String generatedRef = '';
    String senderInfo = '';

    if (_selectedMethod == 'Debit / Credit Card') {
      final holder = _holderNameController.text.trim();
      final cardRaw = _cardNumberController.text;
      final expiry = _expiryController.text.trim();
      final cvv = _cvvController.text.trim();

      if (holder.isEmpty) {
        _showError('Please enter card holder name');
        return;
      }
      if (!AppValidators.isValidCardNumber(cardRaw)) {
        _showError('Invalid card number (failed Luhn check)');
        return;
      }
      if (!AppValidators.isValidExpiry(expiry)) {
        _showError('Card is expired or invalid MM/YY format');
        return;
      }
      if (!AppValidators.isValidCvv(cvv)) {
        _showError('Please enter a valid 3 or 4 digit CVV');
        return;
      }

      final lastFour = cardRaw.replaceAll(RegExp(r'\D'), '').length >= 4
          ? cardRaw.replaceAll(RegExp(r'\D'), '').substring(cardRaw.replaceAll(RegExp(r'\D'), '').length - 4)
          : 'XXXX';
      senderInfo = 'Card ending in $lastFour ($holder)';
      final authCode = (DateTime.now().millisecondsSinceEpoch % 900000 + 100000).toString();
      generatedRef = 'AUTH-CARD-$authCode';
    } else if (_selectedMethod == 'JazzCash' || _selectedMethod == 'EasyPaisa') {
      final phone = _senderPhoneController.text.trim();
      final tid = _walletTidController.text.trim();

      if (!AppValidators.isValidMobileWallet(phone)) {
        _showError('Enter a valid 11-digit sender mobile number (03XXXXXXXXX)');
        return;
      }
      if (!AppValidators.isValidTransactionId(tid)) {
        _showError('Please enter a valid 6-20 character Transaction ID (TID) from your SMS');
        return;
      }

      senderInfo = phone;
      final prefix = _selectedMethod == 'JazzCash' ? 'JC' : 'EP';
      generatedRef = '$prefix-$tid';
    } else if (_selectedMethod == 'Bank Transfer (Raast)') {
      final sender = _bankSenderNameController.text.trim();
      final tid = _bankTidController.text.trim();

      if (sender.isEmpty) {
        _showError('Please enter sender bank name & account title');
        return;
      }
      if (!AppValidators.isValidTransactionId(tid)) {
        _showError('Please enter a valid bank transfer reference / Raast TID (min 6 characters)');
        return;
      }

      senderInfo = sender;
      generatedRef = 'BANK-$tid';
    } else if (_selectedMethod == 'Cash on Service') {
      final authCode = (DateTime.now().millisecondsSinceEpoch % 900000 + 100000).toString();
      senderInfo = 'Cash Settlement';
      generatedRef = 'COD-$authCode';
    }

    setState(() => _isProcessing = true);

    try {
      await Future.delayed(const Duration(milliseconds: 700));
      await _firestoreService.completeBookingPayment(
        bookingId: bookingId,
        method: _selectedMethod,
        transactionRef: generatedRef,
        senderAccount: senderInfo,
        promoCode: _appliedPromo,
      );

      final baseGross = AppValidators.extractNumericPrice(price);
      final netPaid = (baseGross - _discountAmount) > 0 ? (baseGross - _discountAmount) : 0.0;
      if (mounted) {
        setState(() => _isProcessing = false);
        _showSuccessDialog(
          context,
          title: title,
          price: _discountAmount > 0 ? netPaid.toStringAsFixed(0) : price,
          method: _selectedMethod,
          transactionRef: generatedRef,
        );
      }
    } catch (e) {
      debugPrint("Error processing payment: $e");
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Payment failed: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessDialog(
    BuildContext context, {
    required String title,
    required String price,
    required String method,
    required String transactionRef,
  }) {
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
            Text(
              "Payment Confirmed!",
              style: GoogleFonts.poppins(fontSize: 18.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              "Your booking is now Active & Scheduled.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
            ),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Receipt Summary",
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "Verified",
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  _buildReceiptRow("Service", title),
                  _buildReceiptRow("Total Paid", "PKR ${split.gross.toStringAsFixed(0)}", isBold: true, color: AppColors.primary),
                  _buildReceiptRow("Platform Fee (10%)", "PKR ${split.adminFee.toStringAsFixed(0)}"),
                  _buildReceiptRow("Provider Net (90%)", "PKR ${split.providerNet.toStringAsFixed(0)}"),
                  _buildReceiptRow("Method", method),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        "Ref / TID: ",
                        style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                      Expanded(
                        child: Text(
                          transactionRef,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _copyToClipboard(transactionRef, "Transaction Ref"),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(Icons.copy_rounded, size: 14, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                  _buildReceiptRow("Date", nowStr),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AnimatedButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Return to Active Bookings
              },
              text: "Done",
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "$label:",
            style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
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
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: 'Payment Details'),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),

                // --- Booking Summary Card ---
                _buildSummaryCard(title, price, providerId),

                // --- Promo Code Voucher ---
                _buildPromoCodeSection(AppValidators.extractNumericPrice(price)),

                const SizedBox(height: 20),
                Text(
                  'Select Payment Method',
                  style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // --- Payment Methods Scroll List ---
                _buildPaymentMethods(),

                const SizedBox(height: 20),

                // --- Payment Input Form by Selection ---
                if (_selectedMethod == 'JazzCash')
                  _buildJazzCashForm()
                else if (_selectedMethod == 'EasyPaisa')
                  _buildEasyPaisaForm()
                else if (_selectedMethod == 'Bank Transfer (Raast)')
                  _buildBankForm()
                else if (_selectedMethod == 'Debit / Credit Card')
                  _buildCardForm()
                else if (_selectedMethod == 'Cash on Service')
                  _buildCodForm(),

                const SizedBox(height: 30),

                AnimatedButton(
                  onPressed: _isProcessing ? null : () => _handlePayment(context, bookingId, title, price, providerId),
                  text: _isProcessing
                      ? 'Processing...'
                      : (_selectedMethod == 'Cash on Service'
                          ? 'Confirm Cash on Service'
                          : (_discountAmount > 0
                              ? 'Verify & Pay PKR ${((AppValidators.extractNumericPrice(price) - _discountAmount) > 0 ? (AppValidators.extractNumericPrice(price) - _discountAmount) : 0.0).toStringAsFixed(0)}'
                              : 'Verify & Pay ${AppValidators.formatPkr(price)}')),
                  color: const Color(0xFF00675B),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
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
    final effectivePrice = (gross - _discountAmount) > 0 ? (gross - _discountAmount) : 0.0;
    final split = AppValidators.calculateCommissionSplit(effectivePrice);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.mintSurfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Service:',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMuted),
              ),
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
              Text(
                'Base Price:',
                style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PKR ${gross.toStringAsFixed(0)}',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          if (_discountAmount > 0) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  'Promo Voucher ($_appliedPromo):',
                  style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.success, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '- PKR ${_discountAmount.toStringAsFixed(0)}',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.success),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'Platform Fee (10%):',
                style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted),
              ),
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
              Text(
                'Provider Share (90%):',
                style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted),
              ),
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
          const Divider(height: 18),
          Row(
            children: [
              Text(
                'Total Payable:',
                style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PKR ${effectivePrice.toStringAsFixed(0)}',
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

  Widget _buildPromoCodeSection(double baseGross) {
    final hasApplied = _appliedPromo.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: hasApplied ? AppColors.success : AppTheme.borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_offer_outlined, size: 18, color: hasApplied ? AppColors.success : AppTheme.accentColor(context)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasApplied ? 'Promo Applied: $_appliedPromo' : 'Have a Promo or Voucher Code?',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: hasApplied ? AppColors.success : AppTheme.textColor(context),
                  ),
                ),
              ),
              if (hasApplied)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _discountAmount = 0.0;
                      _appliedPromo = '';
                      _promoMessage = null;
                      _promoController.clear();
                    });
                  },
                  child: Text('Remove', style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.red)),
                ),
            ],
          ),
          if (!hasApplied) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promoController,
                    textCapitalization: TextCapitalization.characters,
                    style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'e.g. WELCOME10, ELITE500',
                      hintStyle: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade400),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () {
                    final res = AppValidators.calculatePromoDiscount(
                      rawCode: _promoController.text,
                      grossAmount: baseGross,
                    );
                    setState(() {
                      _promoMessage = res.message;
                      if (res.isValid) {
                        _discountAmount = res.discountAmount;
                        _appliedPromo = res.code;
                      } else {
                        _discountAmount = 0.0;
                        _appliedPromo = '';
                      }
                    });
                  },
                  child: Text('Apply', style: GoogleFonts.poppins(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
          if (_promoMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _promoMessage!,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: hasApplied ? AppColors.success : Colors.red,
                ),
              ),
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
          _buildMethodChip('JazzCash', Icons.account_balance_wallet_rounded),
          _buildMethodChip('EasyPaisa', Icons.phone_android_rounded),
          _buildMethodChip('Bank Transfer (Raast)', Icons.account_balance_rounded),
          _buildMethodChip('Debit / Credit Card', Icons.credit_card_rounded),
          _buildMethodChip('Cash on Service', Icons.payments_rounded),
        ],
      ),
    );
  }

  Widget _buildMethodChip(String method, IconData icon) {
    final bool isSelected = _selectedMethod == method;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = method),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF00675B) : AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? const Color(0xFF00675B) : AppTheme.borderColor(context)),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00675B).withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : AppTheme.textColor(context), size: 18),
            const SizedBox(width: 6),
            Text(
              method,
              style: GoogleFonts.poppins(
                color: isSelected ? Colors.white : AppTheme.textColor(context),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfficialAccountCard({
    required String title,
    required String accountNo,
    required String accountTitle,
    String? extraLabel,
    String? extraValue,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.successSurfaceColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.successBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user_rounded, color: AppTheme.successTextColor(context), size: 18),
              const SizedBox(width: 6),
              Text(
                'Transfer to Official $title Account',
                style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.successTextColor(context)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Number', style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.mutedTextColor(context))),
                  Text(accountNo, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppTheme.textColor(context))),
                ],
              ),
              IconButton(
                icon: Icon(Icons.copy_rounded, size: 18, color: AppTheme.successTextColor(context)),
                tooltip: 'Copy Number',
                onPressed: () => _copyToClipboard(accountNo, 'Account Number'),
              ),
            ],
          ),
          Text('Title: $accountTitle', style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.textColor(context))),
          if (extraLabel != null && extraValue != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '$extraLabel: $extraValue',
                    style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.textColor(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.copy_rounded, size: 16, color: AppTheme.successTextColor(context)),
                  tooltip: 'Copy $extraLabel',
                  onPressed: () => _copyToClipboard(extraValue, extraLabel),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJazzCashForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildOfficialAccountCard(
          title: 'JazzCash',
          accountNo: jazzCashAccount,
          accountTitle: jazzCashTitle,
        ),
        const SizedBox(height: 16),
        Text('Step 2: Enter Sender & Transaction Details', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        _buildTextField(_senderPhoneController, 'Your JazzCash Mobile Number (03XXXXXXXXX)', Icons.phone_android_rounded, keyboardType: TextInputType.phone),
        const SizedBox(height: 12),
        _buildTextField(_walletTidController, 'JazzCash Transaction ID (TID from SMS)', Icons.receipt_long_rounded),
      ],
    );
  }

  Widget _buildEasyPaisaForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildOfficialAccountCard(
          title: 'EasyPaisa',
          accountNo: easyPaisaAccount,
          accountTitle: easyPaisaTitle,
        ),
        const SizedBox(height: 16),
        Text('Step 2: Enter Sender & Transaction Details', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        _buildTextField(_senderPhoneController, 'Your EasyPaisa Mobile Number (03XXXXXXXXX)', Icons.phone_android_rounded, keyboardType: TextInputType.phone),
        const SizedBox(height: 12),
        _buildTextField(_walletTidController, 'EasyPaisa Transaction ID (TID from SMS)', Icons.receipt_long_rounded),
      ],
    );
  }

  Widget _buildBankForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildOfficialAccountCard(
          title: bankName,
          accountNo: bankIban,
          accountTitle: bankTitle,
          extraLabel: 'Raast ID',
          extraValue: bankRaast,
        ),
        const SizedBox(height: 16),
        Text('Step 2: Enter Sender & Bank Reference Details', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        _buildTextField(_bankSenderNameController, 'Sender Bank Name & Account Title', Icons.account_balance_rounded),
        const SizedBox(height: 12),
        _buildTextField(_bankTidController, 'Bank Transfer Reference / Raast TID', Icons.receipt_long_rounded),
      ],
    );
  }

  Widget _buildCardForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Card Information', style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _buildTextField(_holderNameController, 'Card Holder Name', Icons.person_outline),
        const SizedBox(height: 12),
        _buildTextField(_cardNumberController, 'Card Number (16 Digits)', Icons.credit_card, keyboardType: TextInputType.number),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField(_expiryController, 'MM/YY', Icons.calendar_today, keyboardType: TextInputType.datetime)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField(_cvvController, 'CVV', Icons.lock_outline, keyboardType: TextInputType.number, obscureText: true)),
          ],
        ),
      ],
    );
  }

  Widget _buildCodForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.warningSurfaceColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.handshake_rounded, color: Color(0xFFD97706), size: 22),
              const SizedBox(width: 8),
              Text(
                'Pay Cash After Service Completion',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.warningTextColor(context)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'You will pay directly in cash to the service provider after the job is performed to your satisfaction. The 10% platform commission is automatically logged in the ledger.',
            style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.warningSubTextColor(context), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: GoogleFonts.poppins(fontSize: 13.5, color: AppTheme.textColor(context)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context), fontSize: 13),
        prefixIcon: Icon(icon, color: AppTheme.accentColor(context), size: 18),
        filled: true,
        fillColor: AppTheme.canvasColor(context),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF00675B), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      ),
    );
  }
}

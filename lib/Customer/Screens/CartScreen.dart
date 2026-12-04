import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/booking_batch_service.dart';
import '../../services/cart_service.dart';
import '../../services/firestore_service.dart';
import '../../services/promo_wallet_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/validators.dart';
import '../../widgets/promo_wallet_widgets.dart';

/// Multi-service customer booking cart with automatic 5% combo discount, promo code, and wallet credit checkout.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartService _cart = CartService.instance;
  final PromoWalletService _promoService = PromoWalletService();
  final _promoCtrl = TextEditingController();
  final _accountCtrl = TextEditingController();

  String _selectedMethod = 'JazzCash';
  String? _appliedPromo;
  double _promoDiscount = 0;
  String? _promoFeedback;
  double _walletBalance = 0;
  bool _useWallet = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _cart.addListener(_onCartChanged);
    _loadWallet();
  }

  @override
  void dispose() {
    _cart.removeListener(_onCartChanged);
    _promoCtrl.dispose();
    _accountCtrl.dispose();
    super.dispose();
  }

  void _onCartChanged() {
    if (!mounted) return;
    if (_cart.items.isEmpty) {
      setState(() {
        _appliedPromo = null;
        _promoDiscount = 0;
        _promoFeedback = null;
      });
      return;
    }
    if (_appliedPromo != null) {
      _recalcAppliedPromo();
    } else {
      setState(() {});
    }
  }

  Future<void> _recalcAppliedPromo() async {
    final code = _appliedPromo;
    if (code == null || code.isEmpty) return;
    final res = await _promoService.resolvePromoForCheckout(
      rawCode: code,
      grossAmount: _cart.payableSubtotal,
    );
    if (!mounted) return;
    setState(() {
      if (res.isValid) {
        _promoDiscount = res.discountAmount;
        _promoFeedback = res.message;
      } else {
        _appliedPromo = null;
        _promoDiscount = 0;
        _promoFeedback = res.message.isNotEmpty ? res.message : null;
      }
    });
  }

  Future<void> _loadWallet() async {
    try {
      final w = await _promoService.getWalletState();
      if (mounted) setState(() => _walletBalance = w.walletBalance);
    } catch (_) {}
  }

  Future<void> _applyPromo() async {
    final code = _promoCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    final res = await _promoService.resolvePromoForCheckout(
      rawCode: code,
      grossAmount: _cart.payableSubtotal,
    );
    if (res.isValid) {
      try {
        final history = await FirestoreService().getBookings(limit: 200).first;
        final mapped = history
            .map((b) => (
                  promoCode: b['promoCode']?.toString(),
                  status: (b['bookingStatus'] ?? '').toString(),
                ))
            .toList();
        final guard = AppValidators.canRedeemPromoCode(
          rawCode: res.code,
          userBookings: mapped,
        );
        if (!guard.allowed) {
          if (!mounted) return;
          setState(() {
            _appliedPromo = null;
            _promoDiscount = 0;
            _promoFeedback = guard.reason ?? 'Promo code cannot be used again.';
          });
          return;
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      if (res.isValid) {
        _appliedPromo = res.code;
        _promoDiscount = res.discountAmount;
        _promoFeedback = res.message;
      } else {
        _appliedPromo = null;
        _promoDiscount = 0;
        _promoFeedback = res.message.isNotEmpty ? res.message : 'Invalid promo code';
      }
    });
  }

  void _clearPromo() {
    setState(() {
      _appliedPromo = null;
      _promoDiscount = 0;
      _promoFeedback = null;
      _promoCtrl.clear();
    });
  }

  double get _afterPromo {
    final v = _cart.payableSubtotal - _promoDiscount;
    return v < 0 ? 0 : v;
  }

  double get _walletApplied {
    if (!_useWallet || _walletBalance <= 0) return 0;
    return _walletBalance > _afterPromo ? _afterPromo : _walletBalance;
  }

  double get _finalTotal {
    final v = _afterPromo - _walletApplied;
    return v < 0 ? 0 : v;
  }

  Future<void> _checkout() async {
    final validationError = AppValidators.validateCartPaymentAccount(
      _selectedMethod,
      _accountCtrl.text,
    );
    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validationError),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final count = await BookingBatchService().checkoutCart(
        cart: _cart,
        paymentMethod: _selectedMethod,
        senderAccount: _accountCtrl.text.trim(),
        promoCode: _appliedPromo,
        useWalletCredit: _useWallet,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$count services booked & paid together!'),
            backgroundColor: const Color(0xFF00675B),
          ),
        );
        Navigator.pushReplacementNamed(context, '/ActiveBooking');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = AppTheme.textColor(context);
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceColor(context),
        elevation: 0,
        title: Text(
          '${context.tx('cart')} (${_cart.count})',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: fg, fontSize: 18),
        ),
        actions: [
          if (!_cart.isEmpty)
            TextButton(
              onPressed: _busy ? null : _cart.clear,
              child: Text(context.tx('Clear'), style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
      body: _cart.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 64, color: AppTheme.mutedTextColor(context)),
                  const SizedBox(height: 12),
                  Text(
                    context.tx('empty_cart'),
                    style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: fg),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B), foregroundColor: Colors.white),
                    onPressed: () => Navigator.pushReplacementNamed(context, '/ListingScreen'),
                    child: Text(context.tx('Browse Services')),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_cart.count >= 2)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.successSurfaceColor(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.successBorderColor(context)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome_rounded, color: Color(0xFF16A34A), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${context.tx('Multi-Service Combo Bundle unlocked!')} (-PKR ${_cart.multiBundleDiscount.toStringAsFixed(0)})',
                            style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.successTextColor(context)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ..._cart.items.map(
                  (item) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      title: Text(item.title, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text(
                        '${item.scheduledDate} • ${item.scheduledTime} (${item.frequency})\n${item.location}',
                        style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.mutedTextColor(context)),
                      ),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'PKR ${item.netAmount.toStringAsFixed(0)}',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: const Color(0xFF00675B)),
                          ),
                          InkWell(
                            onTap: _busy ? null : () => _cart.removeItem(item.id),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Promo Code (e.g. ELITE10)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B), foregroundColor: Colors.white),
                      onPressed: _applyPromo,
                      child: const Text('Apply'),
                    ),
                    if (_appliedPromo != null) ...[
                      const SizedBox(width: 4),
                      TextButton(
                        onPressed: _clearPromo,
                        child: const Text('Remove', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ],
                ),
                if (_promoFeedback != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _promoFeedback!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: _promoDiscount > 0 ? Colors.green.shade700 : Colors.red,
                      ),
                    ),
                  ),
                CheckoutWalletToggleCard(
                  walletBalance: _walletBalance,
                  appliedWalletAmount: _walletApplied,
                  useWallet: _useWallet,
                  onChanged: (v) => setState(() => _useWallet = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedMethod,
                  decoration: const InputDecoration(
                    labelText: 'Payment Method',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const ['JazzCash', 'EasyPaisa', 'Credit/Debit Card', 'Bank Transfer']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedMethod = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _accountCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Account / Wallet Number / Card Ref',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderColor(context)),
                  ),
                  child: Column(
                    children: [
                      _SummaryLine('Services Gross (${_cart.count})', 'PKR ${_cart.totalGross.toStringAsFixed(0)}'),
                      if (_cart.totalFrequencyDiscount > 0)
                        _SummaryLine('Plan Discounts', '- PKR ${_cart.totalFrequencyDiscount.toStringAsFixed(0)}'),
                      if (_cart.multiBundleDiscount > 0)
                        _SummaryLine('5% Bundle Bonus', '- PKR ${_cart.multiBundleDiscount.toStringAsFixed(0)}'),
                      if (_promoDiscount > 0)
                        _SummaryLine('Promo ($_appliedPromo)', '- PKR ${_promoDiscount.toStringAsFixed(0)}'),
                      if (_walletApplied > 0)
                        _SummaryLine('Wallet Credit', '- PKR ${_walletApplied.toStringAsFixed(0)}'),
                      const Divider(),
                      _SummaryLine('Final Payable', 'PKR ${_finalTotal.toStringAsFixed(0)}', bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00675B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _busy ? null : _checkout,
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    label: Text(
                      _busy ? 'Processing...' : '${AppStrings.tr('checkout_cart')} • PKR ${_finalTotal.toStringAsFixed(0)}',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryLine(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: bold ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: bold ? 15 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? const Color(0xFF00675B) : AppTheme.textColor(context),
            ),
          ),
        ],
      ),
    );
  }
}

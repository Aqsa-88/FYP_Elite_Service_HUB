import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/promo_wallet_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';

/// Displays customer platform wallet balance and lets them redeem a friend's referral code once.
class CustomerWalletClaimRow extends StatelessWidget {
  final double walletBalance;
  final bool referralClaimed;
  final PromoWalletService service;
  final VoidCallback onClaimed;

  const CustomerWalletClaimRow({
    super.key,
    required this.walletBalance,
    required this.referralClaimed,
    required this.service,
    required this.onClaimed,
  });

  Future<void> _openClaimDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final claimed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        bool busy = false;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(
              'Claim Referral Credit',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter a friend\'s ELITE code to add PKR 200 platform credit to your wallet.',
                  style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.mutedTextColor(ctx)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Referral Code (e.g. ELITE-ABC123)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                onPressed: busy
                    ? null
                    : () async {
                        setState(() => busy = true);
                        try {
                          await service.claimReferralCredit(ctrl.text);
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) {
                            setState(() => busy = false);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(e.toString().replaceFirst('Exception: ', '')),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                child: Text(busy ? 'Claiming...' : 'Claim PKR 200'),
              ),
            ],
          ),
        );
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => ctrl.dispose());
    if (claimed == true) {
      onClaimed();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PKR 200 referral credit added to your Wallet!'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.successBorderColor(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tx('Platform Wallet Credit'),
                  style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.mutedTextColor(context)),
                ),
                Text(
                  'PKR ${walletBalance.toStringAsFixed(0)}',
                  style: GoogleFonts.poppins(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.successTextColor(context),
                  ),
                ),
              ],
            ),
          ),
          if (!referralClaimed)
            TextButton.icon(
              onPressed: () => _openClaimDialog(context),
              icon: const Icon(Icons.redeem_rounded, size: 16, color: Color(0xFF16A34A)),
              label: Text(
                context.tx('Claim Friend Code'),
                style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF16A34A)),
              ),
            )
          else
            Chip(
              label: Text(context.tx('Referral Claimed'), style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600)),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}

/// Shows quick PKR 100 / 200 / 500 or custom tip dialog for a Completed booking.
Future<void> showProviderTipDialog(
  BuildContext context, {
  required Map<String, dynamic> booking,
  PromoWalletService? service,
}) async {
  final svc = service ?? PromoWalletService();
  final amountCtrl = TextEditingController(text: '200');
  final tidCtrl = TextEditingController();
  int? selectedPreset = 200;
  String method = 'Wallet Credit';

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      bool busy = false;
      return StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.volunteer_activism_rounded, color: Color(0xFF00675B)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tip Service Provider',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '100% of your tip goes directly to the provider (0% platform fee).',
                  style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.mutedTextColor(ctx)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [100, 200, 500].map((preset) {
                    final sel = selectedPreset == preset;
                    return ChoiceChip(
                      label: Text('PKR $preset'),
                      selected: sel,
                      onSelected: (_) {
                        setState(() {
                          selectedPreset = preset;
                          amountCtrl.text = preset.toString();
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() => selectedPreset = null),
                  decoration: const InputDecoration(
                    labelText: 'Tip Amount (PKR 50 - 10,000)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(
                    labelText: 'Tip Payment Source',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const ['Wallet Credit', 'JazzCash TID', 'EasyPaisa TID']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => method = v);
                  },
                ),
                if (method != 'Wallet Credit') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: tidCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Payment Transaction ID (TID)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B), foregroundColor: Colors.white),
              onPressed: busy
                  ? null
                  : () async {
                      final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                      setState(() => busy = true);
                      try {
                        await svc.sendProviderTip(
                          bookingId: booking['id'].toString(),
                          amount: amt,
                          method: method,
                          transactionRef: tidCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('PKR ${amt.toStringAsFixed(0)} tip sent!'),
                              backgroundColor: const Color(0xFF00675B),
                            ),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setState(() => busy = false);
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(e.toString().replaceFirst('Exception: ', '')),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                icon: const Icon(Icons.favorite_rounded, size: 15),
                label: Text(busy ? 'Sending...' : 'Send Tip'),
              ),
            ],
          ),
        );
      },
    );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    amountCtrl.dispose();
    tidCtrl.dispose();
  });
}

/// Reusable checkout switch to apply available Customer Wallet Credit.
class CheckoutWalletToggleCard extends StatelessWidget {
  final double walletBalance;
  final double appliedWalletAmount;
  final bool useWallet;
  final ValueChanged<bool> onChanged;

  const CheckoutWalletToggleCard({
    super.key,
    required this.walletBalance,
    required this.appliedWalletAmount,
    required this.useWallet,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (walletBalance <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: AppTheme.successSurfaceColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppTheme.successBorderColor(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: useWallet,
            activeThumbColor: const Color(0xFF16A34A),
            onChanged: onChanged,
            title: Text(
              'Use Wallet Credit (PKR ${walletBalance.toStringAsFixed(0)} available)',
              style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              useWallet && appliedWalletAmount > 0
                  ? 'Deducting PKR ${appliedWalletAmount.toStringAsFixed(0)} from total'
                  : 'Toggle to pay less using referral credit',
              style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.mutedTextColor(context)),
            ),
          ),
        ),
      ),
    );
  }
}

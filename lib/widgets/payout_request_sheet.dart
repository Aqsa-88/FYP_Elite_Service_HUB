import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/services/payout_service.dart';
import 'package:elite_services_hub/theme/app_theme.dart';

/// Compact card displaying withdrawable provider balance and payout history trigger.
class ProviderWalletPayoutCard extends StatelessWidget {
  final double totalEarnings;

  const ProviderWalletPayoutCard({
    super.key,
    required this.totalEarnings,
  });

  @override
  Widget build(BuildContext context) {
    final payoutService = PayoutService();
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: payoutService.getProviderPayouts(),
      builder: (context, snapshot) {
        final payouts = snapshot.data ?? [];
        final summary = PayoutService.computeBalanceSummary(
          totalEarned: totalEarnings,
          payouts: payouts,
        );

        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Withdrawable Wallet Balance',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.mutedTextColor(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'PKR ${summary.available.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF00675B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => PayoutRequestSheet.show(
                      context,
                      totalEarnings: totalEarnings,
                      payoutService: payoutService,
                    ),
                    icon: const Icon(Icons.account_balance_rounded, size: 16),
                    label: const Text('Withdraw'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00675B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _MiniStat(
                    label: 'Pending Payouts',
                    value: 'PKR ${summary.pendingAmount.toStringAsFixed(0)}',
                    color: Colors.orange.shade700,
                  ),
                  _MiniStat(
                    label: 'Paid Out',
                    value: 'PKR ${summary.paidOut.toStringAsFixed(0)}',
                    color: Colors.green.shade700,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

/// Interactive bottom sheet allowing Providers to request a payout and track history.
class PayoutRequestSheet extends StatefulWidget {
  final double totalEarnings;
  final PayoutService payoutService;

  const PayoutRequestSheet({
    super.key,
    required this.totalEarnings,
    required this.payoutService,
  });

  static Future<void> show(
    BuildContext context, {
    required double totalEarnings,
    PayoutService? payoutService,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => PayoutRequestSheet(
        totalEarnings: totalEarnings,
        payoutService: payoutService ?? PayoutService(),
      ),
    );
  }

  @override
  State<PayoutRequestSheet> createState() => _PayoutRequestSheetState();
}

class _PayoutRequestSheetState extends State<PayoutRequestSheet> {
  final _titleController = TextEditingController();
  final _numberController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedMethod = PayoutService.supportedMethods.first;
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _numberController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit(double available) async {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    setState(() => _submitting = true);
    try {
      await widget.payoutService.requestPayout(
        amount: amount,
        method: _selectedMethod,
        accountTitle: _titleController.text,
        accountNumber: _numberController.text,
        availableBalance: available,
      );
      _amountController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payout request sent to Admin for processing.'),
            backgroundColor: Colors.green,
          ),
        );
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (_, scrollCtrl) => StreamBuilder<List<Map<String, dynamic>>>(
        stream: widget.payoutService.getProviderPayouts(),
        builder: (context, snapshot) {
          final payouts = snapshot.data ?? [];
          final summary = PayoutService.computeBalanceSummary(
            totalEarned: widget.totalEarnings,
            payouts: payouts,
          );

          return Padding(
            padding: EdgeInsets.fromLTRB(18, 16, 18, 16 + bottomInset),
            child: ListView(
              controller: scrollCtrl,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Withdraw Earnings',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00675B).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Available to Withdraw:',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      Text(
                        'PKR ${summary.available.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: Color(0xFF00675B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Payout Method',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: PayoutService.supportedMethods
                      .map(
                        (m) => ChoiceChip(
                          label: Text(m),
                          selected: _selectedMethod == m,
                          onSelected: (_) => setState(() => _selectedMethod = m),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Account Holder Name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _numberController,
                  decoration: InputDecoration(
                    labelText: _selectedMethod == 'Bank Transfer'
                        ? 'Bank Name & Account / IBAN'
                        : '$_selectedMethod Mobile Number',
                    hintText: _selectedMethod == 'Bank Transfer' ? 'HBL PK..' : '03001234567',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Amount (Min PKR 500)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: summary.available >= PayoutService.minimumPayoutPkr
                          ? () => _amountController.text =
                              summary.available.floorToDouble().toStringAsFixed(0)
                          : null,
                      child: const Text('Use Max'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submitting ? null : () => _submit(summary.available),
                    icon: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded, size: 17),
                    label: Text(_submitting ? 'Submitting...' : 'Submit Payout Request'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00675B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 6),
                Text(
                  'Recent Payout History (${payouts.length})',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (payouts.isEmpty)
                  Text(
                    'No payout requests yet.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.mutedTextColor(context)),
                  )
                else
                  ...payouts.map((p) => _PayoutHistoryRow(payout: p)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PayoutHistoryRow extends StatelessWidget {
  final Map<String, dynamic> payout;

  const _PayoutHistoryRow({required this.payout});

  @override
  Widget build(BuildContext context) {
    final status = (payout['status'] ?? 'Pending').toString();
    final isPaid = status.toLowerCase() == 'paid';
    final isRejected = status.toLowerCase() == 'rejected';
    final badgeColor = isPaid
        ? Colors.green
        : (isRejected ? Colors.red : Colors.orange.shade800);
    final ts = payout['createdAt'] as Timestamp?;
    final dateStr = ts != null ? DateFormat('dd MMM yyyy').format(ts.toDate()) : 'Just now';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PKR ${payout['amount'] ?? 0} • ${payout['method'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Text(
                  '${payout['accountTitle'] ?? ''} (${payout['accountNumber'] ?? ''}) • $dateStr',
                  style: TextStyle(fontSize: 11.5, color: AppTheme.mutedTextColor(context)),
                ),
                if (payout['payoutRef'] != null && payout['payoutRef'].toString().isNotEmpty)
                  Text(
                    'Ref: ${payout['payoutRef']}',
                    style: TextStyle(fontSize: 11, color: Colors.green.shade700, fontWeight: FontWeight.w600),
                  ),
                if (payout['adminNote'] != null && payout['adminNote'].toString().isNotEmpty)
                  Text(
                    'Note: ${payout['adminNote']}',
                    style: TextStyle(fontSize: 11, color: Colors.red.shade700),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeColor),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_dialogs.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import '../../services/firestore_service.dart';
import '../../models/transaction_model.dart';
import 'FeedbackScreen.dart';
import 'package:intl/intl.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({Key? key}) : super(key: key);

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: "Transaction History"),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                const SizedBox(height: 10.0),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search Transactions',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppTheme.canvasColor(context),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.0),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.0),
                        borderSide: BorderSide(
                          color: Colors.grey.withOpacity(0.2),
                          width: 1.0,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.0),
                        borderSide: const BorderSide(
                          color: Color(0xFF00675B),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16.0),

                Expanded(
                  child: StreamBuilder<List<TransactionModel>>(
                    stream: _firestoreService.getTransactions(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      if (snapshot.hasError) {
                        return Center(child: Text("Error: ${snapshot.error}"));
                      }

                      final allTransactions = snapshot.data ?? [];
                      final transactions = _searchQuery.isEmpty
                          ? allTransactions
                          : allTransactions
                              .where((t) =>
                                  t.title.toLowerCase().contains(_searchQuery) ||
                                  t.status.toLowerCase().contains(_searchQuery))
                              .toList();

                      if (transactions.isEmpty) {
                        return const Center(child: Text("No transactions yet."));
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final transaction = transactions[index];
                          return AppFadeSlideIn(
                            index: index,
                            child: _buildTransactionCard(transaction),
                          );
                        },
                      );
                    }
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionCard(TransactionModel transaction) {
    final dateStr = DateFormat('dd-MM-yyyy').format(transaction.timestamp);
    final statusColor = transaction.status == 'Completed'
        ? AppColors.success
        : transaction.status == 'Pending'
            ? AppColors.warning
            : AppColors.danger;
    final gross = transaction.grossAmount ?? AppValidators.extractNumericPrice(transaction.amount);
    final split = AppValidators.calculateCommissionSplit(gross);
    final adminFee = transaction.platformFee ?? split.adminFee;

    return AppHoverCard(
      margin: const EdgeInsets.only(bottom: 14.0),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  transaction.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14.5, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  transaction.status,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          Text(
            'Amount: ${AppValidators.formatPkr(transaction.amount)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary),
          ),
          if (adminFee > 0 && !transaction.title.toLowerCase().startsWith('ad boost'))
            Text(
              'Includes 10% Platform Fee (PKR ${adminFee.toStringAsFixed(0)} → Admin Account)',
              style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted),
            ),
          const SizedBox(height: 2.0),
          Text('Date: $dateStr', style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 12.0),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _showReceiptDialog(transaction, dateStr),
                  icon: const Icon(Icons.receipt_long, size: 15, color: AppColors.primary),
                  label: Text('Receipt', style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    minimumSize: const Size(88, 36),
                  ),
                ),
                AnimatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FeedbackScreen(
                          transactionTitle: transaction.title,
                          bookingId: transaction.bookingId,
                        ),
                      ),
                    );
                  },
                  text: 'Feedback',
                  color: AppColors.primary,
                  width: 102,
                  height: 36,
                  fontSize: 12,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showReceiptDialog(TransactionModel t, String dateStr) {
    final gross = t.grossAmount ?? AppValidators.extractNumericPrice(t.amount);
    final split = AppValidators.calculateCommissionSplit(gross);
    final fee = t.platformFee ?? split.adminFee;
    final net = t.providerEarning ?? split.providerNet;

    AppDialogs.showAnimated(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: AppColors.mintSurface, shape: BoxShape.circle),
              child: const Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Text('Payment Receipt', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Receipt ID: ${t.id.isNotEmpty ? t.id : 'TXN'}', style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted)),
            const Divider(height: 16),
            Text('Service: ${t.title}', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5)),
            const SizedBox(height: 6),
            Text('Total Paid: PKR ${t.amount}', style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.w700)),
            if (fee > 0 && !t.title.toLowerCase().startsWith('ad boost')) ...[
              const SizedBox(height: 4),
              Text('10% Admin Commission: PKR ${fee.toStringAsFixed(0)}', style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted)),
              Text('90% Provider Share: PKR ${net.toStringAsFixed(0)}', style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted)),
            ],
            const SizedBox(height: 6),
            Text('Status: ${t.status}', style: GoogleFonts.poppins(fontSize: 13)),
            const SizedBox(height: 4),
            Text('Date: $dateStr', style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textMuted)),
          ],
        ),
        actions: [
          AnimatedButton(
            onPressed: () => Navigator.pop(ctx),
            text: 'Close',
            color: AppColors.primary,
            width: 100,
            height: 38,
            fontSize: 13,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import 'package:elite_services_hub/widgets/booking_invoice_sheet.dart';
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
                        return const AppSkeletonList(count: 4, cardHeight: 112);
                      }
                      
                      if (snapshot.hasError) {
                        return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: AppColors.danger)));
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
                        return Center(child: Text(context.tx("No transactions yet.")));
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
    final lowerSt = transaction.status.trim().toLowerCase();
    final statusColor = lowerSt == 'completed'
        ? AppColors.success
        : lowerSt == 'pending'
            ? AppColors.warning
            : lowerSt == 'refunded'
                ? const Color(0xFF7C3AED)
                : AppColors.danger;
    final gross = transaction.grossAmount ?? AppValidators.extractNumericPrice(transaction.amount);
    final split = AppValidators.calculateCommissionSplit(gross);
    final adminFee = transaction.platformFee ?? split.adminFee;
    final isBoost = transaction.title.toLowerCase().startsWith('ad boost');
    final canReview = lowerSt == 'completed' &&
        !isBoost &&
        !transaction.isTip &&
        (transaction.bookingId ?? '').trim().isNotEmpty;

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
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppTheme.textColor(context),
                  ),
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
                  context.tx(transaction.status),
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          Text(
            '${context.tx('Amount')}: ${AppValidators.formatPkr(transaction.amount)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.accentColor(context)),
          ),
          if (adminFee > 0 && !isBoost && !transaction.isTip && lowerSt != 'refunded')
            Text(
              'Includes 10% Platform Fee (PKR ${adminFee.toStringAsFixed(0)} → Admin Account)',
              style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.mutedTextColor(context)),
            ),
          const SizedBox(height: 2.0),
          Text('${context.tx('Date')}: $dateStr', style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.mutedTextColor(context))),
          const SizedBox(height: 12.0),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () => BookingInvoiceSheet.showFromTransaction(context, transaction),
                  icon: Icon(Icons.receipt_long, size: 15, color: AppTheme.accentColor(context)),
                  label: Text(context.tx('Receipt'), style: GoogleFonts.poppins(color: AppTheme.accentColor(context), fontSize: 12, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppTheme.accentColor(context)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    minimumSize: const Size(88, 36),
                  ),
                ),
                if (canReview)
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
                    text: context.tx('Feedback'),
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
}

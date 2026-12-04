import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/services/firestore_service.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/widgets/app_motion.dart';
import 'package:elite_services_hub/widgets/booking_invoice_sheet.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final Color primaryColor = const Color(0xFF00675B);
  final Color secondaryColor = const Color(0xFFFB8C00);
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Please Login")));

    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: "Transaction History"),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchBar(),
              Expanded(
                child: StreamBuilder<List<TransactionModel>>(
                  stream: FirestoreService().getTransactions(),
                  builder: (context, snapshot) {
                     if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            "Unable to load transactions: ${snapshot.error}",
                            style: const TextStyle(color: AppColors.danger),
                            textAlign: TextAlign.center,
                          ),
                        );
                     }
                     if (snapshot.connectionState == ConnectionState.waiting) {
                        return const AppSkeletonList(count: 4, cardHeight: 112);
                     }
                     if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(child: Text("No transactions found."));
                     }

                     final transactions = _searchQuery.isEmpty
                         ? snapshot.data!
                         : snapshot.data!
                             .where((t) =>
                                 t.title.toLowerCase().contains(_searchQuery) ||
                                 t.status.toLowerCase().contains(_searchQuery))
                             .toList();
                     if (transactions.isEmpty) {
                        return const Center(child: Text("No matching transactions."));
                     }

                    return ListView.builder(
                      padding: const EdgeInsets.only(top: 8),
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        return AppFadeSlideIn(
                          index: index,
                          child: TransactionCardItem(
                            transaction: transactions[index],
                            secondaryColor: secondaryColor,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        style: TextStyle(color: AppTheme.textColor(context)),
        decoration: InputDecoration(
          hintText: "Search Transactions",
          prefixIcon: Icon(Icons.search, color: AppTheme.mutedTextColor(context)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: AppTheme.canvasColor(context),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 15,
            horizontal: 10,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// NEW: Animated Card Item with Hover Logic
// ---------------------------------------------------------
class TransactionCardItem extends StatefulWidget {
  final TransactionModel transaction;
  final Color secondaryColor;

  const TransactionCardItem({
    super.key,
    required this.transaction,
    required this.secondaryColor,
  });

  @override
  State<TransactionCardItem> createState() => _TransactionCardItemState();
}

class _TransactionCardItemState extends State<TransactionCardItem> {
  bool _isHovered = false;

  Color _getStatusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'completed': return Colors.green;
      case 'pending': return widget.secondaryColor;
      case 'refunded': return const Color(0xFF7C3AED);
      case 'failed': return Colors.red;
      default: return Colors.blue; 
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(widget.transaction.status);
    final statusText = widget.transaction.status;
    final dateStr = DateFormat('dd-MM-yyyy').format(widget.transaction.timestamp);

    final labelStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.mutedTextColor(context));
    final valueStyle = TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.textColor(context));

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(15),
        // SCALE AND LIFT EFFECT
        transform: _isHovered
            ? (Matrix4.translationValues(0, -2, 0)..scale(1.03))
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? Colors.black.withOpacity(0.15)
                  : Colors.grey.withOpacity(0.2),
              spreadRadius: _isHovered ? 4 : 2,
              blurRadius: _isHovered ? 15 : 5,
              offset: Offset(0, _isHovered ? 6 : 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.transaction.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textColor(context)),
            ),
            const SizedBox(height: 8),
            Builder(builder: (_) {
              final titleLower = widget.transaction.title.toLowerCase();
              final isBoost = titleLower.startsWith('ad boost');
              final isTip = !isBoost &&
                  (widget.transaction.isTip ||
                      (widget.transaction.commissionRate != null &&
                          widget.transaction.commissionRate == 0) ||
                      titleLower.contains('tip'));
              final isRefund =
                  widget.transaction.status.trim().toLowerCase() == 'refunded';
              final gross = widget.transaction.grossAmount ??
                  AppValidators.extractNumericPrice(widget.transaction.amount);
              final split = AppValidators.calculateCommissionSplit(gross);
              final fee = widget.transaction.platformFee ?? split.adminFee;
              final net = widget.transaction.providerEarning ?? split.providerNet;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildRow("Gross Amount :", AppValidators.formatPkr(widget.transaction.amount), labelStyle, valueStyle),
                  if (isTip && !isRefund && gross > 0)
                    _buildRow(
                      "Tip Share (100%) :",
                      "PKR ${(widget.transaction.providerEarning ?? gross).toStringAsFixed(0)}",
                      labelStyle.copyWith(fontSize: 13, color: AppColors.primary),
                      valueStyle.copyWith(fontSize: 13.5, color: AppColors.primary),
                    )
                  else if (!isBoost && !isRefund && gross > 0) ...[
                    _buildRow("10% Admin Fee :", "- PKR ${fee.toStringAsFixed(0)}", labelStyle.copyWith(fontSize: 12.5, color: AppColors.textMuted), valueStyle.copyWith(fontSize: 12.5, color: AppColors.warning)),
                    _buildRow("Your Net (90%) :", "PKR ${net.toStringAsFixed(0)}", labelStyle.copyWith(fontSize: 13, color: AppColors.primary), valueStyle.copyWith(fontSize: 13.5, color: AppColors.primary)),
                  ],
                ],
              );
            }),
            _buildRow("Date :", dateStr, labelStyle, valueStyle),
            _buildRow(
                "Status :",
                statusText,
                labelStyle.copyWith(color: Colors.green.shade700),
                valueStyle.copyWith(color: statusColor)
            ),
            _buildRow(
              "Reference :",
              (widget.transaction.bookingId != null && widget.transaction.bookingId!.trim().isNotEmpty)
                  ? (widget.transaction.bookingId!.length > 8
                      ? widget.transaction.bookingId!.substring(0, 8)
                      : widget.transaction.bookingId!)
                  : (widget.transaction.title.toLowerCase().startsWith('ad boost') ? 'Ad Boost' : 'N/A'),
              labelStyle,
              valueStyle,
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => BookingInvoiceSheet.showFromTransaction(context, widget.transaction),
                icon: const Icon(Icons.receipt_long_outlined, size: 16, color: Color(0xFF00675B)),
                label: const Text(
                  'View Invoice',
                  style: TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.w600, fontSize: 12.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, TextStyle lStyle, TextStyle vStyle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: lStyle),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: vStyle,
            ),
          ),
        ],
      ),
    );
  }
}
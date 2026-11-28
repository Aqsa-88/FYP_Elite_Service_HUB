import 'package:flutter/material.dart';
import 'package:elite_services_hub/widgets/animated_button.dart';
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
      backgroundColor: Colors.white,
       appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black), 
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Transaction History", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black)),
      ),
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
                      fillColor: Colors.grey.shade50,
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
                          return _buildTransactionCard(transaction);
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
        ? Colors.green
        : transaction.status == 'Pending'
            ? Colors.orange[800]!
            : Colors.red;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: Colors.grey.withOpacity(0.2),
          width: 1.0,
        ),
      ),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              transaction.title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4.0),
            Row(
              children: [
                const SizedBox(width: 80, child: Text('Amount : ')),
                const SizedBox(width: 20.0),
                Text(transaction.amount),
              ],
            ),
            const SizedBox(height: 4.0),
            Row(
              children: [
                const SizedBox(width: 80, child: Text('Date : ')),
                const SizedBox(width: 20.0),
                Text(dateStr),
              ],
            ),
            const SizedBox(height: 4.0),
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: Text(
                    'Status : ',
                    style: TextStyle(color: statusColor),
                  ),
                ),
                const SizedBox(width: 20.0),
                Text(
                  transaction.status,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16.0),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _showReceiptDialog(transaction, dateStr),
                  icon: const Icon(Icons.receipt_long, size: 16, color: Color(0xFF00675B)),
                  label: const Text('Receipt', style: TextStyle(color: Color(0xFF00675B), fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF00675B)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size(90, 35),
                  ),
                ),
                const SizedBox(width: 10),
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
                  color: const Color(0xFF00675B),
                  width: 100,
                  height: 35,
                  fontSize: 12,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showReceiptDialog(TransactionModel t, String dateStr) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Payment Receipt', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Receipt ID: ${t.id.isNotEmpty ? t.id : 'TXN'}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const Divider(),
            Text('Service: ${t.title}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('Amount: PKR ${t.amount}', style: const TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Status: ${t.status}'),
            const SizedBox(height: 6),
            Text('Date: $dateStr'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }
}

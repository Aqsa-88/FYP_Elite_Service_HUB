import 'package:flutter/material.dart';

// --- Transaction Data Model ---
enum TransactionStatus { completed, pending, failed }

class Transaction {
  final String serviceName;
  final String amount;
  final String date;
  final TransactionStatus status;
  final String customerName;

  const Transaction({
    required this.serviceName,
    required this.amount,
    required this.date,
    required this.status,
    required this.customerName,
  });
}

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final Color primaryColor = const Color(0xFF008080);
  final Color secondaryColor = const Color(0xFFFB8C00);

  final List<Transaction> transactions = const [
    Transaction(
      serviceName: "Spacious Family house",
      amount: "PKR 75000",
      date: "12-06-2025",
      status: TransactionStatus.completed,
      customerName: "Nayab Ahmad",
    ),
    Transaction(
      serviceName: "Luxury Car Rental",
      amount: "PKR 79000",
      date: "12-06-2025",
      status: TransactionStatus.pending,
      customerName: "Nayab Ahmad",
    ),
    Transaction(
      serviceName: "Event Photographer",
      amount: "PKR 15000",
      date: "12-06-2025",
      status: TransactionStatus.completed,
      customerName: "Nayab Ahmad",
    ),
    Transaction(
      serviceName: "Interior Designing Project",
      amount: "PKR 120000",
      date: "11-06-2025",
      status: TransactionStatus.failed,
      customerName: "Ali Hassan",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
         appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black), // Back Arrow
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Transaction History",style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.black)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchBar(),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(top: 8),
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    // Yahan humne animated card widget use kiya hai
                    return TransactionCardItem(
                      transaction: transactions[index],
                      secondaryColor: secondaryColor,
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
        color: Colors.white,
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
        decoration: InputDecoration(
          hintText: "Search Booking",
          prefixIcon: const Icon(Icons.menu, color: Colors.grey),
          suffixIcon: const Icon(Icons.search, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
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
  final Transaction transaction;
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

  Color _getStatusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.completed: return Colors.green;
      case TransactionStatus.pending: return widget.secondaryColor;
      case TransactionStatus.failed: return Colors.red;
    }
  }

  String _getStatusText(TransactionStatus status) {
    return status.toString().split('.').last.substring(0, 1).toUpperCase() +
        status.toString().split('.').last.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(widget.transaction.status);
    final statusText = _getStatusText(widget.transaction.status);

    const labelStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black87);
    const valueStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black);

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
            ? (Matrix4.identity()..scale(1.03)..translate(0, -2))
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: Colors.white,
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
              widget.transaction.serviceName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
            ),
            const SizedBox(height: 10),
            _buildRow("Amount :", widget.transaction.amount, labelStyle, valueStyle),
            _buildRow("Date :", widget.transaction.date, labelStyle, valueStyle),
            _buildRow(
                "Status :",
                statusText,
                labelStyle.copyWith(color: Colors.green.shade700),
                valueStyle.copyWith(color: statusColor)
            ),
            _buildRow("Customer Name :", widget.transaction.customerName, labelStyle, valueStyle),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, TextStyle lStyle, TextStyle vStyle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: lStyle),
          Text(value, style: vStyle),
        ],
      ),
    );
  }
}
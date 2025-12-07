import 'package:flutter/material.dart';

// --- Transaction Data Model ---
enum TransactionStatus {
  completed,
  pending,
  failed,
}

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
  const TransactionHistoryScreen({Key? key}) : super(key: key);

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  // Primary color for the theme (using the Dark Teal color from previous screens)
  final Color primaryColor = const Color(0xFF008080);
  final Color secondaryColor = const Color(0xFFFB8C00); // Orange

  // --- Dummy Data ---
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

  // --- Helper to get Status color and text ---
  Color _getStatusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.completed:
        return Colors.green;
      case TransactionStatus.pending:
        return secondaryColor; // Orange
      case TransactionStatus.failed:
        return Colors.red;
    }
  }

  String _getStatusText(TransactionStatus status) {
    return status.toString().split('.').last.substring(0, 1).toUpperCase() +
        status.toString().split('.').last.substring(1);
  }

  // --- Widget for a single Transaction Card ---
  Widget _buildTransactionCard(Transaction transaction) {
    final statusColor = _getStatusColor(transaction.status);
    final statusText = _getStatusText(transaction.status);

    // Common Text Style for labels
    const labelStyle = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: Colors.black87,
    );
    // Common Text Style for values
    const valueStyle = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: Colors.black,
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            transaction.serviceName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 10),
          // Amount Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Amount :", style: labelStyle),
              Text(transaction.amount, style: valueStyle),
            ],
          ),
          // Date Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Date :", style: labelStyle),
              Text(transaction.date, style: valueStyle),
            ],
          ),
          // Status Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Status :",
                style: labelStyle.copyWith(color: Colors.green.shade700),
              ),
              Text(
                statusText,
                style: valueStyle.copyWith(color: statusColor),
              ),
            ],
          ),
          // Customer Name Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Customer Name :", style: labelStyle),
              Text(transaction.customerName, style: valueStyle),
            ],
          ),
        ],
      ),
    );
  }

  // --- Search Bar Widget (Reused from previous screens) ---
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
          contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Transaction History",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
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
                    return _buildTransactionCard(transactions[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
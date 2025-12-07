// lib/screens/transaction_history_screen.dart
import 'package:flutter/material.dart';

import 'FeedbackScreen .dart';
// Ensure this path is correct

// Define the Transaction class.
// For larger projects, this would typically be in 'lib/models/transaction.dart'
class Transaction {
  final String title;
  final String amount;
  final String date;
  final String status; // e.g., 'Completed', 'Pending', 'Cancelled'

  const Transaction({
    required this.title,
    required this.amount,
    required this.date,
    required this.status,
  });
}

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({Key? key}) : super(key: key);

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  // Dummy data for transaction history as per the image
  final List<Transaction> transactions = const [
    Transaction(
      title: 'Spacious Family house',
      amount: 'PKR 75000',
      date: '12-06-2025',
      status: 'Completed',
    ),
    Transaction(
      title: 'Luxury Car Rental',
      amount: 'PKR 75000', // Amount changed to match image
      date: '12-06-2025', // Date changed to match image
      status: 'Completed',
    ),
    Transaction(
      title: 'Event Photographer',
      amount: 'PKR 15000',
      date: '12-06-2025', // Date changed to match image
      status: 'Completed',
    ),
    // You can add more dummy transactions here
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The overall background color of the screen (Scaffold) is now white
      backgroundColor: Colors.white,

      appBar: AppBar(
        // AppBar is transparent with no title or elevation
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false, // No back button as per image
      ),
      extendBodyBehindAppBar: true,

      // Body content extends behind the transparent AppBar
      body: Column(
        children: [
          // This SizedBox creates space at the top, effectively pushing content down
          // to account for the transparent AppBar and the status bar.
          const SizedBox(height: 50.0),

          // Adjust this value as needed for proper spacing from the top
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              // Align content to the left
              children: [
                // "Transaction History" title in the body as per image
                const Text(
                  'Transaction History',
                  style: TextStyle(
                    fontSize: 34,
                    // Large font size as per image
                    fontWeight: FontWeight.bold,

                    color: Colors.black, // Text color is black
                  ),
                ),
                const SizedBox(height: 16.0),
                // Space between title and search bar

                // Search Bar TextField
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search Services',
                    // Hint text as per image
                    prefixIcon: const Icon(Icons.menu),
                    // Menu icon as per image
                    suffixIcon: const Icon(Icons.search),
                    // Search icon as per image
                    filled: true,
                    fillColor: Colors.white,
                    // White background for TextField
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.0),
                      // Rounded corners
                      borderSide: BorderSide.none, // No default border line
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.0),
                      borderSide: BorderSide(
                        color: Colors.grey.withOpacity(0.2),
                        // Border opacity set to 20%
                        width: 1.0,
                      ), // Subtle grey border when enabled
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.0),
                      borderSide: const BorderSide(
                        color: Colors.blue,
                        width: 2.0,
                      ), // Blue border when focused
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16.0),

          // Space between search bar and cards
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 0.0,
              ),
              // Padding around the list of cards
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final transaction = transactions[index];
                return Card(
                  color: Colors.white,
                  // White background for each card
                  margin: const EdgeInsets.only(bottom: 16.0),
                  // Space between cards
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      15,
                    ), // Rounded corners for cards
                    side: BorderSide(
                      color: Colors.grey.withOpacity(0.2),
                      // Card border with 20% opacity
                      width: 1.0,
                    ),
                  ),
                  elevation: 4,
                  // Card shadow
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      // Align content to the left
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
                            const Text('Amount : '),
                            const SizedBox(width: 58.0),
                            // Add horizontal space here
                            Text(transaction.amount),
                          ],
                        ),
                        const SizedBox(height: 4.0),
                        Row(
                          children: [
                            const Text('Date : '),
                            const SizedBox(width: 75.0),
                            // Add horizontal space here
                            Text(transaction.date),
                          ],
                        ),
                        const SizedBox(height: 4.0),
                        Row(
                          children: [
                            Text(
                              // Changed from const Text to Text so its color can be dynamic
                              'Status : ',
                              style: TextStyle(
                                // Dynamically set the color of the "Status :" label
                                color: transaction.status == 'Completed'
                                    ? Colors
                                          .green // Green for Completed
                                    : transaction.status == 'Pending'
                                    ? Colors
                                          .orange[800] // Darker orange for Pending
                                    : Colors.red, // Red for Cancelled
                              ),
                            ),
                            const SizedBox(width: 65.0),
                            // Fixed space as requested

                            // Dynamically set the color of the transaction.status text
                            Text(
                              transaction.status,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: transaction.status == 'Completed'
                                    ? Colors
                                          .green // Green for Completed
                                    : transaction.status == 'Pending'
                                    ? Colors
                                          .orange[800] // Darker orange for Pending
                                    : Colors.red, // Red for Cancelled
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16.0),

                        // Space before Feedback button
                        Align(
                          alignment: Alignment.bottomRight,
                          // Align button to bottom right
                          child: ElevatedButton(
                            onPressed: () {
                              // Navigate to feedback screen
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => FeedbackScreen(
                                    transactionTitle: transaction.title,
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF76CFD2),
                              // Button color
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  22,
                                ), // Button rounded corners
                              ),
                            ),
                            child: const Text(
                              'Feedback',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10.0),
          Center(
            child: Container(
              width: 150,
              height: 5,
              color: Colors.black, // Black line at the bottom
            ),
          ),
          const SizedBox(height: 10.0),
        ],
      ),
    );
  }
}

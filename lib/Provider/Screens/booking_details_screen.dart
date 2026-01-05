import 'package:flutter/material.dart';

// --- Booking Data Model ---
enum BookingStatus {
  cancelled,
  confirmed,
  pending,
}

class BookingDetail {
  final String customerName;
  final String serviceName;
  final String price;
  final BookingStatus bookingStatus;
  final String paymentStatus;
  final String date;

  const BookingDetail({
    required this.customerName,
    required this.serviceName,
    required this.price,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.date,
  });
}

class BookingDetailsScreen extends StatelessWidget {
  const BookingDetailsScreen({Key? key}) : super(key: key);

  // --- Theme Colors ---
  final Color primaryColor = const Color(0xFF008080); // Teal
  final Color cancelledColor = const Color(0xFFE53935); // Red
  final Color confirmedColor = const Color(0xFF43A047); // Green
  final Color pendingColor = const Color(0xFFFB8C00); // Orange

  // --- Dummy Data ---
  final List<BookingDetail> bookings = const [
    BookingDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      price: "PKR 75000/month",
      bookingStatus: BookingStatus.cancelled,
      paymentStatus: "Paid",
      date: "Date 22 June 2025",
    ),
    BookingDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      price: "PKR 75000/month",
      bookingStatus: BookingStatus.confirmed,
      paymentStatus: "Paid",
      date: "Date 22 June 2025",
    ),
    BookingDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      price: "PKR 75000/month",
      bookingStatus: BookingStatus.pending,
      paymentStatus: "Pending",
      date: "Date 22 June 2025",
    ),
    BookingDetail(
      customerName: "Ahmad ALI",
      serviceName: "Spacious Family house",
      price: "PKR 75000/month",
      bookingStatus: BookingStatus.pending,
      paymentStatus: "Pending",
      date: "Date 20 June 2025",
    ),
  ];

  // --- Helper to get color based on Booking Status ---
  Color _getBookingStatusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.cancelled:
        return cancelledColor;
      case BookingStatus.confirmed:
        return confirmedColor;
      case BookingStatus.pending:
        return pendingColor;
    }
  }

  // --- Widget for Status Badges ---
  Widget _buildStatusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  // --- Widget for a single booking card ---
  Widget _buildBookingCard(BookingDetail detail) {
    final statusColor = _getBookingStatusColor(detail.bookingStatus);

    // Helper function for consistent detail rows
    Widget _buildDetailRow(String label, Widget valueWidget, {Color? labelColor}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Row(
          children: [
            SizedBox(
              width: 120, // Aligning labels
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                  color: labelColor ?? Colors.black87,
                ),
              ),
            ),
            const Text(
              ": ",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            Expanded(
              child: valueWidget,
            ),
          ],
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Booking Summary",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Divider(height: 20, thickness: 1),

            _buildDetailRow(
              "Customer Name",
              Text(detail.customerName, style: const TextStyle(fontSize: 15)),
            ),
            _buildDetailRow(
              "Services",
              Text(detail.serviceName, style: const TextStyle(fontSize: 15)),
            ),
            _buildDetailRow(
              "Price",
              Text(
                detail.price,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
            _buildDetailRow(
              "Booking Status",
              _buildStatusBadge(
                detail.bookingStatus.toString().split('.').last.toUpperCase(),
                statusColor,
              ),
            ),
            _buildDetailRow(
              "Payment Status",
              _buildStatusBadge(
                detail.paymentStatus,
                detail.paymentStatus == "Paid" ? confirmedColor : pendingColor,
              ),
            ),
            _buildDetailRow(
              "Date",
              Text(detail.date, style: const TextStyle(fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }

  // --- Search Bar Widget ---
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
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: const Icon(Icons.menu, color: Colors.grey),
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
      backgroundColor: Colors.grey.shade50,
       appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black), // Back Arrow
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Booking Details",style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.black)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: ListView.builder(
                  itemCount: bookings.length,
                  itemBuilder: (context, index) {
                    return _buildBookingCard(bookings[index]);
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
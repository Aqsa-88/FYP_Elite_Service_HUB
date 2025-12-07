// lib/screens/active_booking_screen.dart
import 'package:flutter/material.dart';

import 'ServiceDetailsScreen.dart'; // For Payment Now button navigation

// Define Booking model
class Booking {
  final String imageUrl;
  final String title;
  final String price;
  final String location;
  final String description;
  final String bookingStatus; // e.g., 'Pending', 'Active'
  final String timeRange; // e.g., 'Mon-Fri, 10am-6pm'

  const Booking({
    required this.imageUrl,
    required this.title,
    required this.price,
    required this.location,
    required this.description,
    required this.bookingStatus,
    required this.timeRange,
  });
}

class ActiveBookingScreen extends StatefulWidget {
  const ActiveBookingScreen({Key? key}) : super(key: key);

  @override
  State<ActiveBookingScreen> createState() => _ActiveBookingScreenState();
}

class _ActiveBookingScreenState extends State<ActiveBookingScreen> {
  // Dummy data for active bookings matching image
  final List<Booking> activeBookings = [
    const Booking(
      imageUrl: 'assets/images/booking1.png',
      // Placeholder image
      title: 'Spacious Family house',
      price: 'PKR 75000/month',
      location: 'Lahore',
      timeRange: 'Mon-Fri, 10am-6pm',
      description:
      'That is perisious deal for special person that is amazing. So Come first and Buy it.',
      bookingStatus: 'Pending', //
    ),
    const Booking(
      imageUrl: 'assets/images/booking1.png',
      // Placeholder image
      title: 'lahore to Multan',
      price: 'PKR 15000/ticket',
      location: 'Lahore',
      timeRange: 'Mon-Fri, 10am-6pm',
      description:
      'That is perisious deal for special person that is amazing. So Come first and Buy it.',
      bookingStatus: 'Active', //
    ),
  ];

  // --- Dialog Functions ---

  // Function to show the "Cancel Booking Confirmation" dialog
  Future<void> _showCancelConfirmationDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User must tap a button
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          backgroundColor: const Color(0xFFFFFF),
          // Match app background
          title: const Text(
            'Cancel Booking Confirmation',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          content: const SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  'Are you Sure you want to cancel this Booking?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(); // Dismiss dialog
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF76CFD2), // Button color
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: const Text(
                    'No',
                    style: TextStyle(color: Colors.white),
                  ), // Text color
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(); // Dismiss current dialog
                    _showBookingCancelledDialog(
                      context,
                    ); // Show cancelled confirmation
                    // Implement actual cancellation logic here (e.g., update booking status in list)
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF76CFD2), // Button color
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: const Text(
                    'Yes',
                    style: TextStyle(color: Colors.white),
                  ), // Text color
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // Function to show the "Booking Cancelled" confirmation dialog
  Future<void> _showBookingCancelledDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: true, // Can dismiss by tapping outside
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          backgroundColor: const Color(0xFFE0F7FA), // Match app background
          title: const Text(
            'Cancel Booking Confirmation', // Title from image
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          content: const SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  'Your Booking are Cancel .........', // Text from image
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
          // No action buttons needed as per image
        );
      },
    );
  }

  // Function to show the "Proceed to Payment" confirmation dialog
  Future<void> _showPaymentConfirmationDialog(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          backgroundColor: const Color(0xFFE0F7FA),
          // Match app background
          title: const Text(
            'Confirm Payment',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          content: const SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  'Are you sure you want to proceed to the payment screen?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(false); // User chose No
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF76CFD2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: const Text(
                    'No',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(true); // User chose Yes
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF76CFD2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: const Text(
                    'Yes',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ).then((confirmed) {
      if (confirmed == true) {
        // Navigator.push(
        //   context,
        //   MaterialPageRoute(builder: (context) => const PaymentScreen()),
        // );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0F7FA), // Light blue background
      appBar: AppBar(
        backgroundColor: Colors.white, // Transparent AppBar
        elevation: 0,
        automaticallyImplyLeading: false, // No back button
      ),
      extendBodyBehindAppBar: true, // Body extends behind AppBar
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top padding to account for transparent AppBar and status bar
          const SizedBox(height: 50.0),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // "Active Booking" Title
                const Text(
                  'Active Booking',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,

                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 13.0), // Space below title
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search Services',
                    prefixIcon: const Icon(Icons.menu),
                    suffixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.0),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.0),
                      borderSide: const BorderSide(
                        color: Colors.grey,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.0),
                      borderSide: const BorderSide(
                        color: Colors.blue,
                        width: 2.0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16.0), // Space between search bar and cards

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: activeBookings.length,
              itemBuilder: (context, index) {
                final booking = activeBookings[index];
                return Card(
                  color: Colors.white,
                  // Card background white
                  margin: const EdgeInsets.only(bottom: 16.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15), // Rounded corners
                  ),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Booking Image
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8.0),
                              child: Image.asset(
                                booking.imageUrl,
                                width: 120,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 16.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    booking.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors
                                          .black, // As per previous design
                                    ),
                                  ),
                                  const SizedBox(height: 4.0),
                                  Text(
                                    booking.price,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.blue,
                                      //decoration: TextDecoration.underline,
                                    ),
                                  ),
                                  const SizedBox(height: 4.0),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        size: 16,
                                        color: Colors.black,
                                      ),
                                      const SizedBox(width: 4.0),
                                      Text(
                                        booking.location,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4.0),
                                  Text(
                                    booking.timeRange, // Display time range
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16.0),
                        // Description
                        Text(
                          booking.description,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 16.0),
                        // Booking Status

                        // Inside your ListView.builder, where you display booking.bookingStatus:
                        Row(
                          children: [
                            const Text(
                              'Booking Status : ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            // Added a small gap between label and status tag

                            // The dynamically colored status text inside a Container
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                                vertical: 4.0,
                              ),
                              // Padding inside the container
                              decoration: BoxDecoration(
                                color: booking.bookingStatus == 'Pending'
                                    ? Colors.orange.withOpacity(
                                  0.2,
                                ) // Lighter orange shade for background
                                    : Colors.green.withOpacity(0.2),
                                // Lighter green shade for background
                                borderRadius: BorderRadius.circular(
                                  15.0,
                                ), // Slightly rounded corners for the tag
                              ),
                              child: Text(
                                booking.bookingStatus,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: booking.bookingStatus == 'Pending'
                                      ? Colors
                                      .orange[800] // Darker orange for text
                                      : Colors
                                      .green[800], // Darker green for text
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16.0),

                        // Action Buttons (Payment Now/Delete or View/Cancel)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            if (booking.bookingStatus ==
                                'Pending') // Buttons for Pending status
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    _showPaymentConfirmationDialog(
                                      context,
                                    ); // Show payment confirmation
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF76CFD2),
                                    // Button color
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                  child: const Text(
                                    'Payment Now',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 10),
                            if (booking.bookingStatus ==
                                'Pending') // Delete button for Pending
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    _showCancelConfirmationDialog(
                                      context,
                                    ); // Use cancel dialog for Delete
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF76CFD2),
                                    // Button color
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                  child: const Text(
                                    'Delete',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            if (booking.bookingStatus ==
                                'Active') // Buttons for Active status
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    var service;
                                    Navigator.pushNamed(
                                      context,
                                      '/DetailScreen',
                                      arguments:
                                      service, // Pass the 'service' object here
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF76CFD2),
                                    // Button color
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                  child: const Text(
                                    'View',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 10),
                            if (booking.bookingStatus ==
                                'Active') // Cancel button for Active
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    _showCancelConfirmationDialog(
                                      context,
                                    ); // Show cancel confirmation
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF76CFD2),
                                    // Button color
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                  child: const Text(
                                    'Cancel',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                          ],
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
              color: Colors.black, // Bottom indicator line
            ),
          ),
          const SizedBox(height: 10.0),
        ],
      ),
    );
  }
}

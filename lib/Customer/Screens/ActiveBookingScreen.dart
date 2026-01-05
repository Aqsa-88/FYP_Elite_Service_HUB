import 'package:flutter/material.dart';

class Booking {
  final String imageUrl;
  final String title;
  final String price;
  final String location;
  final String description;
  final String bookingStatus;
  final String timeRange;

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
  // Updated list with 3 new different cards
  List<Booking> activeBookings = [
    const Booking(
      imageUrl: 'assets/images/booking1.png',
      title: 'Spacious Family house',
      price: 'PKR 75000/month',
      location: 'Lahore',
      timeRange: 'Mon-Fri, 10am-6pm',
      description: 'Precious deal for special person. Amazing location.',
      bookingStatus: 'Pending',
    ),
    const Booking(
      imageUrl: 'assets/images/booking2.png',
      title: 'Lahore to Multan Bus',
      price: 'PKR 15000/ticket',
      location: 'Terminal 1',
      timeRange: 'Departure: 10pm',
      description: 'Luxury AC Sleeper bus with premium services.',
      bookingStatus: 'Active',
    ),
    const Booking(
      imageUrl: 'assets/images/house.jpeg',
      title: 'Home Cleaning Service',
      price: 'PKR 5000/visit',
      location: 'Gulberg, Lahore',
      timeRange: 'Sat-Sun, 9am-12pm',
      description: 'Full house deep cleaning including kitchen and washrooms.',
      bookingStatus: 'Pending',
    ),
    const Booking(
      imageUrl: 'assets/images/car.jpeg',
      title: 'Car Engine Tuning',
      price: 'PKR 12000/service',
      location: 'DHA Phase 5',
      timeRange: 'Mon-Wed, 11am-5pm',
      description: 'Complete engine checkup and oil change service.',
      bookingStatus: 'Active',
    ),
    const Booking(
      imageUrl: 'assets/images/booking6.png',
      title: 'Electrician Service',
      price: 'PKR 2000/hour',
      location: 'Johar Town',
      timeRange: 'Anytime',
      description: 'Expert for wiring and appliance repairs.',
      bookingStatus: 'Pending',
    ),
  ];

  // --- Popup logic for Delete ---
  void _confirmDelete(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Booking"),
        content: const Text("Kya aap waqai is booking ko delete karna chahte hain?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("No")),
          TextButton(
            onPressed: () {
              setState(() { activeBookings.removeAt(index); });
              Navigator.pop(context);
            },
            child: const Text("Yes, Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // --- Popup logic for Cancel (Chat with Provider) ---
  void _showCancelAndChatPopup(Booking booking) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Cancel Service", textAlign: TextAlign.center),
        content: const Text(
          "Inform / Message to the Provider then service cancel.",
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF76CFD2)),
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pushNamed(
                  context,
                  '/ChatScreen',
                  arguments: {'providerName': booking.title, 'providerCategory': 'Support'},
                );
              },
              child: const Text("Chat With Provider", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Background White
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black), // Back Arrow
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Active Booking", style: TextStyle(color: Colors.black)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: activeBookings.length,
        itemBuilder: (context, index) {
          final booking = activeBookings[index];
          return Card(
            elevation: 3,
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(booking.imageUrl, width: 90, height: 90, fit: BoxFit.cover, 
                          errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[300], width: 90, height: 90, child: const Icon(Icons.image))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(booking.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(booking.price, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w600)),
                            Text(booking.location, style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Divider(),
                  ),
                  Text(booking.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (booking.bookingStatus == 'Pending') ...[
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF76CFD2)),
                            onPressed: () => Navigator.pushNamed(context, '/PaymentScreen'),
                            child: const Text("Payment Now", style: TextStyle(color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[400]),
                            onPressed: () => _confirmDelete(index), // Delete Popup
                            child: const Text("Delete", style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                      if (booking.bookingStatus == 'Active') ...[
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[400]),
                            onPressed: () => Navigator.pushNamed(context, '/myactivescreen'),
                            child: const Text("View", style: TextStyle(color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[400]),
                            onPressed: () => _showCancelAndChatPopup(booking), // Cancel/Chat Popup
                            child: const Text("Cancel", style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
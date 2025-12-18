
// lib/screens/notification_screen.dart
import 'package:flutter/material.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0F7FA), // Light blue background
      appBar: AppBar(
        backgroundColor: Colors.transparent, // Transparent AppBar
        elevation: 0,
        automaticallyImplyLeading:
        false, // No back button as it's a main nav screen
      ),
      extendBodyBehindAppBar: true, // Body extends behind transparent AppBar

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top padding for transparent AppBar and status bar
          const SizedBox(height: 50.0),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // "Notification" Title
                const Text(
                  'Notification',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16.0),

                // Notification Text Content
                const Text(
                  'You can choose between a banner ad with your own \n'
                      'design in the app\'s home screen.',
                  style: TextStyle(fontSize: 14, color: Colors.black),
                ),
                const SizedBox(height: 8.0),
                const Text(
                  'Pin your thread to your favorite section for the \n'
                      'required duration.',
                  style: TextStyle(fontSize: 14, color: Colors.black),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24.0),
          // Space before the featured ad card

          // Featured Ad/Service Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15), // Rounded corners
              ),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main image for the ad
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8.0),
                      child: Image.asset(
                        'assets/images/house_ad_placeholder.png',
                        // Placeholder image for the ad
                        width: double.infinity,
                        height: 150,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12.0),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Small avatar
                        const CircleAvatar(
                          radius: 20,
                          backgroundImage: AssetImage(
                            'assets/images/Avatar.png',
                          ), // Reusing Avatar image
                        ),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Spacious Family house',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                              SizedBox(height: 4.0),
                              Text(
                                'New featured add in this',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16.0),
                    // Interaction icons and counts
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildInteractionIcon(Icons.favorite_border, '1.2K'),
                        _buildInteractionIcon(Icons.chat_bubble_outline, '450'),
                        _buildInteractionIcon(Icons.repeat, '750'),
                        // Representing share/repost
                        _buildInteractionIcon(
                          Icons.remove_red_eye_outlined,
                          '1.4K',
                        ),
                        _buildInteractionIcon(Icons.share, '750'),
                        // Share icon
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Using Spacer to push the content up, if you want a fixed bottom bar.
          // If this is part of a MainNavBar, the MainNavBar handles its own bottom content.
          const Spacer(),
          // This bottom indicator line is part of the `MainNavBar`'s Scaffold,
          // so it shouldn't be here if NotificationScreen is a child of MainNavBar.
          // For standalone view, you'd keep it.
          // Center(
          //   child: Container(
          //     width: 150,
          //     height: 5,
          //     color: Colors.black,
          //   ),
          // ),
          // const SizedBox(height: 10.0),
        ],
      ),
    );
  }

  Widget _buildInteractionIcon(IconData icon, String count) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.black54),
        const SizedBox(width: 4),
        Text(
          count,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }
}

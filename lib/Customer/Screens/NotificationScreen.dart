// lib/screens/notification_screen.dart
import 'package:flutter/material.dart';
import 'user_custom_nav_bar.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  // Card hover effect ke liye scale state
  double _cardScale = 1.0;

  @override
  Widget build(BuildContext context) {
    const Color tealGreen = Color(0xFF328484);

    return Scaffold(
      backgroundColor: Colors.white, // ✅ Background pure white kar diya gaya
       appBar: AppBar(
          automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text("Notification",style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.black)),
      ),
     // extendBodyBehindAppBar: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 70.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'You can choose between a banner ad with your own design in the app\'s home screen.',
                  style: TextStyle(fontSize: 14, color: Colors.black87),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24.0),

          // --- ✅ Interactive Hover/Scaling Card ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: MouseRegion(
              onEnter: (_) => setState(() => _cardScale = 1.03), // Hover start
              onExit: (_) => setState(() => _cardScale = 1.0),   // Hover end
              child: AnimatedScale(
                scale: _cardScale,
                duration: const Duration(milliseconds: 200),
                child: GestureDetector(
                  onTap: () => print("Card Tapped!"), // Poora card clickable hai
                  child: Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: Colors.grey.shade100),
                    ),
                    elevation: 8,
                    shadowColor: Colors.black26,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ✅ Network Image URL implementation
                          ClipRRect(
                            borderRadius: BorderRadius.circular(15.0),
                            child: Image.network(
                              'https://images.unsplash.com/photo-1568605114967-8130f3a36994?auto=format&fit=crop&q=80&w=1000', // Real House URL
                              width: double.infinity,
                              height: 160,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                return progress == null ? child : const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
                              },
                            ),
                          ),
                          const SizedBox(height: 15.0),
                          Row(
                            children: [
                              const CircleAvatar(
                                radius: 22,
                                backgroundImage: AssetImage('assets/images/Avatar.png'), // As it is
                              ),
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Spacious Family house',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                                    ),
                                    Text(
                                      'New featured ad in this section',
                                      style: TextStyle(fontSize: 13, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 30),
                          // ✅ Workable Icons with InkWell
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildWorkableIcon(Icons.favorite_border, Icons.favorite, Colors.red, '1.2K'),
                              _buildWorkableIcon(Icons.chat_bubble_outline, Icons.chat_bubble, tealGreen, '450'),
                              _buildWorkableIcon(Icons.repeat, Icons.repeat, Colors.green, '750'),
                              _buildWorkableIcon(Icons.share, Icons.share, Colors.blue, 'Share'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: 2,
        onItemTapped: (index) {},
      ),
    );
  }

  // ✅ Workable Icon Widget (Click karne par color change aur effect)
  Widget _buildWorkableIcon(IconData normalIcon, IconData activeIcon, Color activeColor, String count) {
    bool isPressed = false;
    return StatefulBuilder(
      builder: (context, setStateInternal) {
        return InkWell(
          onTap: () {
            setStateInternal(() => isPressed = !isPressed);
            print("Action triggered!");
          },
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Icon(
                  isPressed ? activeIcon : normalIcon,
                  size: 22,
                  color: isPressed ? activeColor : Colors.black54,
                ),
                const SizedBox(width: 4),
                Text(
                  count,
                  style: TextStyle(
                    fontSize: 12, 
                    color: isPressed ? activeColor : Colors.black54,
                    fontWeight: isPressed ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
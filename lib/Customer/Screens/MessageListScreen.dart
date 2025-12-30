// lib/screens/message_list_screen.dart
import 'package:flutter/material.dart';

import '../../ChatScreen.dart'; // To navigate to individual chat

// Represents a single message thread in the list
class MessageThread {
  final String imageUrl;
  final String title;
  final String lastMessage;
  final bool isActive; // For the green dot indicator
  final bool isRead;
  final bool isPinned; // For the Pinned tab

  const MessageThread({
    required this.imageUrl,
    required this.title,
    required this.lastMessage,
    this.isActive = false,
    this.isRead = true,
    this.isPinned = false,
  });
}

class MessageListScreen extends StatefulWidget {
  const MessageListScreen({Key? key}) : super(key: key);

  @override
  State<MessageListScreen> createState() => _MessageListScreenState();
}

class _MessageListScreenState extends State<MessageListScreen> {
  String _selectedTab = 'All'; // State for filter tabs

  final List<MessageThread> _messageThreads = const [
    MessageThread(
      imageUrl: 'assets/images/house_handshake.png',
      // Placeholder
      title: 'Spacious Family house',
      lastMessage: 'Hy, I have a question about.......',
      isActive: true,
      // Example for green dot
      isRead: false,
      isPinned: true,
    ),
    MessageThread(
      imageUrl: 'assets/images/cars_rental.png',
      // Placeholder
      title: 'Luxury Car Rental',
      lastMessage: 'Sure, I can help you with that.',
      isActive: false,
      isRead: true,
      isPinned: false,
    ),
    MessageThread(
      imageUrl: 'assets/images/event_photographer.png',
      // Placeholder
      title: 'Event Photographer',
      lastMessage: 'What are your requirements?',
      isActive: true,
      isRead: false,
      isPinned: false,
    ),
    MessageThread(
      imageUrl: 'assets/images/flight_booking.png',
      // Placeholder
      title: 'Lahore to Multan',
      lastMessage: 'Your flight is confirmed.',
      isActive: false,
      isRead: true,
      isPinned: true,
    ),
  ];

  List<MessageThread> get _filteredThreads {
    if (_selectedTab == 'All') {
      return _messageThreads;
    } else if (_selectedTab == 'Read') {
      return _messageThreads.where((thread) => thread.isRead).toList();
    } else if (_selectedTab == 'Unread') {
      return _messageThreads.where((thread) => !thread.isRead).toList();
    } else if (_selectedTab == 'Pinned') {
      return _messageThreads.where((thread) => thread.isPinned).toList();
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0F7FA), // Light blue background
      appBar: AppBar(
        backgroundColor: Colors.transparent, // Transparent AppBar
        elevation: 0,
        automaticallyImplyLeading: false, // No back button
      ),
      extendBodyBehindAppBar: true, // Body extends behind AppBar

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
                // "Message" Title
                const Text(
                  'Message',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16.0), // Space below title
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
                const SizedBox(height: 16.0),

                // Filter Tabs: All, Read, Unread, Pinned
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTab('All'),
                    _buildTab('Read'),
                    _buildTab('Unread'),
                    _buildTab('Pinned'),
                  ],
                ),
                const SizedBox(height: 16.0),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 0,
              ),
              itemCount: _filteredThreads.length,
              itemBuilder: (context, index) {
                final thread = _filteredThreads[index];
                return GestureDetector(
                  onTap: () {
                    // Navigate to the chat screen for this provider
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(
                          providerName: thread.title,
                          providerCategory:
                          'Service Provider', // Placeholder category
                        ),
                      ),
                    );
                  },
                  child: Card(
                    color: Colors.white,
                    // Card background white
                    margin: const EdgeInsets.only(bottom: 12.0),
                    // Space between cards
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        15,
                      ), // Rounded corners
                    ),
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        children: [
                          // User Avatar/Image
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundImage: AssetImage(
                                  thread.imageUrl,
                                ), // Use provider image
                              ),
                              if (thread.isActive) // Green active dot
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12.0),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  thread.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                                Text(
                                  thread.lastMessage,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow
                                      .ellipsis, // Truncate long messages
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom Navigation Bar
          Container(
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white, // White background for bottom bar
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  spreadRadius: 2,
                  blurRadius: 5,
                  offset: const Offset(0, -3), // Shadow at the top
                ),
              ],
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Icon(Icons.home_outlined, color: Colors.blueGrey, size: 30),
                Icon(Icons.mail_outline, color: Colors.blueGrey, size: 30),
                Icon(
                  Icons.notifications_outlined,
                  color: Colors.blueGrey,
                  size: 30,
                ),
                Icon(Icons.person_outline, color: Colors.blueGrey, size: 30),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String tabName) {
    bool isSelected = _selectedTab == tabName;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = tabName;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF76CFD2) : Colors.white,
          // Active tab color
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.grey.withOpacity(0.5),
          ),
        ),
        child: Text(
          tabName,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.grey[700], // Text color
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

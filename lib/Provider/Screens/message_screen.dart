import 'package:flutter/material.dart';
import '../../Customer/Screens/ChatScreen.dart';

// --- Import the Custom Navigation Bar Widget ---
// Note: You must adjust the path according to your project structure.
import 'custom_nav_bar.dart';

// 💥 یہاں ChatScreen کا امپورٹ شامل کریں! 💥
// مثال کے طور پر: import '../screens/chat_screen.dart';
// میں اس فائل میں امپورٹ نہیں کر سکتا، لہذا آپ خود شامل کریں۔
// فرض کریں کہ آپ نے یہ امپورٹ شامل کر لیا ہے۔
// آپ کی ChatScreen کلاس کی تعریف نیچے دی گئی ہے
class ChatScreen extends StatefulWidget {
  final String providerName;
  final String providerCategory;

  const ChatScreen({
    Key? key,
    required this.providerName,
    required this.providerCategory,
  }) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}
class _ChatScreenState extends State<ChatScreen> {
  // Simplistic State for ChatScreen just to satisfy the import requirement
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.providerName)),
      body: const Center(child: Text("Chat Screen Placeholder")),
    );
  }
}
// ------------------------------------------

// --- Message Filter Categories ---
enum MessageFilter {
  all,
  read,
  unread,
  pined,
}

// --- Chat Data Model ---
class ChatMessage {
  final String serviceName;
  final String lastMessage;
  final String imageUrl;
  final bool isUnread;
  final bool isPinned;

  const ChatMessage({
    required this.serviceName,
    required this.lastMessage,
    required this.imageUrl,
    this.isUnread = false,
    this.isPinned = false,
  });
}

class MessageScreen extends StatefulWidget {
  const MessageScreen({Key? key}) : super(key: key);

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  // --- Navigation State for CustomNavBar ---
  int _selectedIndex = 1;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    // Navigation logic (pushReplacementNamed) is handled inside CustomNavBar
  }
  // ------------------------------------------

  MessageFilter selectedFilter = MessageFilter.all;
  final Color primaryColor = const Color(0xFFFB8C00); // Orange for active filter/primary

  // --- Dummy Data ---
  final List<ChatMessage> allChats = const [
    ChatMessage(
      serviceName: "Spacious Family house",
      lastMessage: "Hi, I have a question about the availability...",
      imageUrl: "https://placehold.co/100x100/3498db/ffffff?text=U1",
      isUnread: true,
    ),
    ChatMessage(
      serviceName: "Event Photographer",
      lastMessage: "I've paid the advance. Please confirm the date.",
      imageUrl: "https://placehold.co/100x100/27ae60/ffffff?text=U2",
      isUnread: false,
    ),
    ChatMessage(
      serviceName: "Flight Booking (LHE-MUL)",
      lastMessage: "Is this price for one way or return trip?",
      imageUrl: "https://placehold.co/100x100/8e44ad/ffffff?text=U3",
      isUnread: false,
      isPinned: true,
    ),
    ChatMessage(
      serviceName: "Car Rental - Civic 2020",
      lastMessage: "Thank you for the quick response.",
      imageUrl: "https://placehold.co/100x100/e67e22/ffffff?text=U4",
      isUnread: true,
      isPinned: true,
    ),
  ];

  // --- Filter Logic ---
  List<ChatMessage> get filteredChats {
    switch (selectedFilter) {
      case MessageFilter.read:
        return allChats.where((chat) => !chat.isUnread).toList();
      case MessageFilter.unread:
        return allChats.where((chat) => chat.isUnread).toList();
      case MessageFilter.pined:
        return allChats.where((chat) => chat.isPinned).toList();
      case MessageFilter.all:
      default:
        return allChats;
    }
  }

  // --- Widget for Filter Buttons ---
  Widget _buildFilterButton(MessageFilter filter) {
    // Converts enum name (e.g., MessageFilter.unread) to a capitalized string (e.g., Unread)
    final String label = filter.toString().split('.').last.substring(0, 1).toUpperCase() +
        filter.toString().split('.').last.substring(1);

    final bool isSelected = selectedFilter == filter;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = filter;
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  // --- Widget for a single Chat Message Row ---
  Widget _buildChatRow(ChatMessage chat) {
    // 💥 GestureDetector added here to handle the click event 💥
    return GestureDetector(
      onTap: () {
        // 💥 Navigator.push استعمال کر کے ChatScreen اوپن کریں 💥
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              providerName: chat.serviceName,
              // Using a placeholder category
              providerCategory: 'Service Chat',
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Profile Picture and Unread Indicator
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(40),
                  child: Image.network(
                    chat.imageUrl,
                    height: 60,
                    width: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 60,
                      width: 60,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person, color: Colors.grey),
                    ),
                  ),
                ),
                // Unread status indicator (Green dot)
                if (chat.isUnread)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),

            // Message Details (Service Name and Last Message)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.serviceName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    chat.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      // Bold text if unread
                      fontWeight: chat.isUnread ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),

            // Pin Icon (if pinned)
            if (chat.isPinned)
              const Padding(
                padding: EdgeInsets.only(left: 8.0),
                child: Icon(Icons.push_pin, color: Colors.blueGrey, size: 20),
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
          hintText: "Search Services",
          // Assuming the leading icon is a menu/filter button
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
          "Message",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28, // Large title font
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
              // Filter Buttons Row
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  children: MessageFilter.values.map((filter) {
                    return _buildFilterButton(filter);
                  }).toList(),
                ),
              ),
              const Divider(height: 1, thickness: 1, color: Colors.black12),
              // Message List
              Expanded(
                child: ListView.builder(
                  itemCount: filteredChats.length,
                  itemBuilder: (context, index) {
                    return _buildChatRow(filteredChats[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      // --- Custom Bottom Navigation Bar Added Here ---
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}
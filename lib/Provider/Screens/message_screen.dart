import 'package:flutter/material.dart';
import 'custom_nav_bar.dart';

// --- Message Filter Categories ---
enum MessageFilter { all, read, unread, pined }

// --- Chat Data Model ---
class ChatMessage {
  final String serviceName;
  final String lastMessage;
  final String imagePath; // Changed from imageUrl to imagePath
  final bool isUnread;
  final bool isPinned;

  const ChatMessage({
    required this.serviceName,
    required this.lastMessage,
    required this.imagePath,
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
  int _selectedIndex = 1;
  MessageFilter selectedFilter = MessageFilter.all;
  final Color primaryColor = const Color(0xFFFB8C00);
  final Color tealBorderColor = const Color(0xFF008080); // Teal Green Color

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  // --- Dummy Data with Asset Paths ---
  // NOTE: Ensure these paths exist in your pubspec.yaml
  final List<ChatMessage> allChats = const [
    ChatMessage(
      serviceName: "Spacious Family house",
      lastMessage: "Hi, I have a question about the availability...",
      imagePath: "assets/images/house.jpeg",
      isUnread: true,
    ),
    ChatMessage(
      serviceName: "Event Photographer",
      lastMessage: "I've paid the advance. Please confirm the date.",
      imagePath: "assets/images/Photographer.jpeg",
      isUnread: false,
    ),
    ChatMessage(
      serviceName: "Flight Booking (LHE-MUL)",
      lastMessage: "Is this price for one way or return trip?",
      imagePath: "assets/images/aroplan.jpeg",
      isUnread: false,
      isPinned: true,
    ),
  ];

  List<ChatMessage> get filteredChats {
    switch (selectedFilter) {
      case MessageFilter.read:
        return allChats.where((chat) => !chat.isUnread).toList();
      case MessageFilter.unread:
        return allChats.where((chat) => chat.isUnread).toList();
      case MessageFilter.pined:
        return allChats.where((chat) => chat.isPinned).toList();
      default:
        return allChats;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Message",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 28,
            color: Colors.black,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchBar(),
              _buildFilterRow(),
              const Divider(height: 1, thickness: 1, color: Colors.black12),
              Expanded(
                child: ListView.builder(
                  itemCount: filteredChats.length,
                  itemBuilder: (context, index) {
                    // 💥 Hover Wrapper Added 💥
                    return _ChatHoverCard(
                      chat: filteredChats[index],
                      tealColor: tealBorderColor,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }

  Widget _buildFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: MessageFilter.values.map((filter) {
          final String label = filter.toString().split('.').last;
          final bool isSelected = selectedFilter == filter;
          return GestureDetector(
            onTap: () => setState(() => selectedFilter = filter),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label[0].toUpperCase() + label.substring(1),
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }).toList(),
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
          hintText: "Search Services",
          prefixIcon: const Icon(Icons.menu, color: Colors.grey),
          suffixIcon: const Icon(Icons.search, color: Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// 💥 NEW: Hoverable Chat Card Widget 💥
class _ChatHoverCard extends StatefulWidget {
  final ChatMessage chat;
  final Color tealColor;

  const _ChatHoverCard({required this.chat, required this.tealColor});

  @override
  State<_ChatHoverCard> createState() => _ChatHoverCardState();
}

class _ChatHoverCardState extends State<_ChatHoverCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/ChatScreen',
            arguments: {
              // 💥 'chat' ki jagah 'widget.chat' use karein 💥
              'providerName': widget.chat.serviceName,
              'providerCategory': 'Service Provider',
              'imagePath': widget.chat.imagePath,
            },
          );
        },

        // onTap: () {
        //   // Navigate to ChatScreen
        //   Navigator.pushNamed(
        //     context,
        //     '/ChatScreen',
        //     arguments: {
        //       'providerName': widget.chat.serviceName,
        //       'providerCategory': 'Service Chat',
        //     },
        //   );
        // },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          // Move up effect
          transform: _isHovered
              ? (Matrix4.identity()..translate(0, -4, 0))
              : Matrix4.identity(),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            // Teal Green Border on Hover
            border: Border.all(
              color: _isHovered ? widget.tealColor : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _isHovered
                    ? widget.tealColor.withOpacity(0.1)
                    : Colors.transparent,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    // 💥 Using Image.asset 💥
                    child: Image.asset(
                      widget.chat.imagePath,
                      height: 55,
                      width: 55,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 55,
                        width: 55,
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.person, color: Colors.white),
                      ),
                    ),
                  ),
                  if (widget.chat.isUnread)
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.chat.serviceName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.chat.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: widget.chat.isUnread
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.chat.isPinned)
                const Icon(Icons.push_pin, color: Colors.blueGrey, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

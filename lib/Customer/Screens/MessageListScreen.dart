import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/chat.dart';
import '../../services/firestore_service.dart';
import '../../utils/image_utils.dart';
import '../../theme/app_theme.dart';
import 'user_custom_nav_bar.dart'; 

class MessageListScreen extends StatefulWidget {
  const MessageListScreen({super.key});

  @override
  State<MessageListScreen> createState() => _MessageListScreenState();
}

class _MessageListScreenState extends State<MessageListScreen> {
  int _selectedIndex = 1;
  String _activeTab = 'All'; // All, Read, Unread, Pined
  String? _selectedChatId; // For teal border effect
  final TextEditingController _searchController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  String get currentUserId => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final fgColor = AppTheme.textColor(context);
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceColor(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Messages',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: fgColor,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterTabs(),
          Expanded(
            child: StreamBuilder<List<ChatRoomModel>>(
              stream: _firestoreService.getMyChats(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                var chats = snapshot.data ?? [];

                // 1. Search Filtering (Name, Service Title, or Last Message)
                if (_searchController.text.isNotEmpty) {
                  final q = _searchController.text.toLowerCase();
                  chats = chats.where((chat) {
                    final name = _getOtherUserName(chat).toLowerCase();
                    final svc = (chat.serviceTitle ?? '').toLowerCase();
                    final last = chat.lastMessage.toLowerCase();
                    return name.contains(q) || svc.contains(q) || last.contains(q);
                  }).toList();
                }

                // 2. Sorting (Pinned > Date)
                chats.sort((a, b) {
                  bool aPinned = a.pinnedBy[currentUserId] == true;
                  bool bPinned = b.pinnedBy[currentUserId] == true;
                  if (aPinned != bPinned) return aPinned ? -1 : 1;
                  return b.lastMessageTime.compareTo(a.lastMessageTime);
                });

                // 3. Tab Filtering
                if (_activeTab == 'Unread') {
                  chats = chats.where((chat) => (chat.unreadCount[currentUserId] ?? 0) > 0).toList();
                } else if (_activeTab == 'Read') {
                  chats = chats.where((chat) => (chat.unreadCount[currentUserId] ?? 0) == 0).toList();
                } else if (_activeTab == 'Pinned') {
                  chats = chats.where((chat) => chat.pinnedBy[currentUserId] == true).toList();
                }

                if (chats.isEmpty) return const Center(child: Text("No messages found."));

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: chats.length,
                  itemBuilder: (context, index) {
                    return _buildChatTile(chats[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (val) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search by name, service, or message',
            hintStyle: GoogleFonts.poppins(color: Colors.grey, fontSize: 14),
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    final tabs = ['All', 'Read', 'Unread', 'Pinned'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: tabs.map((tab) {
          final isSelected = _activeTab == tab;
          return GestureDetector(
            onTap: () => setState(() => _activeTab = tab),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1B5E57) : AppTheme.surfaceColor(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? const Color(0xFF1B5E57) : AppTheme.accentColor(context)),
              ),
              child: Text(
                tab,
                style: GoogleFonts.poppins(
                  color: isSelected ? Colors.white : AppTheme.accentColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getOtherUserName(ChatRoomModel chat) {
    final otherUserId = chat.users.firstWhere((id) => id != currentUserId, orElse: () => '');
    if (chat.userInfo != null && chat.userInfo![otherUserId] != null) {
      return chat.userInfo![otherUserId]['name'] ?? 'User';
    }
    return 'User';
  }

  Widget _buildChatTile(ChatRoomModel chat) {
    final otherUserId = chat.users.firstWhere((id) => id != currentUserId, orElse: () => '');
    final name = _getOtherUserName(chat);
    final isPinned = chat.pinnedBy[currentUserId] == true;
    final unreadCount = chat.unreadCount[currentUserId] ?? 0;
    final isSelected = _selectedChatId == chat.id;
    debugPrint("Chat ${chat.id}: unreadCount=$unreadCount for user $currentUserId");

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: unreadCount > 0
            ? AppTheme.mintSurfaceColor(context)
            : AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isSelected 
              ? const Color(0xFF00675B) 
              : (unreadCount > 0 ? const Color(0xFF00675B).withOpacity(0.3) : Colors.transparent),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: unreadCount > 0 
              ? const Color(0xFF00675B).withOpacity(0.15) 
              : Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (unreadCount > 0)
            Positioned(
              left: 0,
              top: 20,
              bottom: 20,
              child: Container(
                width: 4,
                decoration: const BoxDecoration(
                  color: Color(0xFF00675B),
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                ),
              ),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onLongPress: () => _firestoreService.togglePinChat(chat.id, isPinned),
              onTap: () async {
                setState(() => _selectedChatId = chat.id);
                await Future.delayed(const Duration(milliseconds: 200));
                _firestoreService.markAsRead(chat.id);
                if (mounted) {
                  Navigator.pushNamed(context, '/ChatScreen', arguments: {
                    'receiverId': otherUserId,
                    'receiverName': name,
                    'receiverImage': chat.serviceImage,
                    'serviceId': chat.serviceId,
                    'serviceTitle': chat.serviceTitle,
                  });
                }
              },
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            leading: SizedBox(
              width: 60,
              height: 60,
              child: Stack(
                children: [
                  StreamBuilder<DocumentSnapshot>(
                    stream: _firestoreService.getUserStatus(otherUserId),
                    builder: (context, snapshot) {
                      bool isOnline = false;
                      String? currentProfileImage;
                      try {
                        final data = snapshot.data?.data() as Map<String, dynamic>?;
                        isOnline = data?['isOnline'] ?? false;
                        currentProfileImage = data?['profileImage'];
                      } catch (_) {}
                      
                      // Priority: Live Profile Image > Chat Room Saved Image (Service)
                      final displayImage = currentProfileImage ?? chat.serviceImage;
                      final avatarImg = ImageUtils.safeImageProvider(displayImage);

                      return Stack(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: const Color(0xFFCAEEEF),
                            backgroundImage: avatarImg,
                            child: avatarImg == null
                                ? const Icon(Icons.person, color: Color(0xFF00675B))
                                : null,
                          ),
                          if (isOnline)
                            Positioned(
                              bottom: 2,
                              right: 2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          if (unreadCount > 0)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade700,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 4, spreadRadius: 1)
                                  ]
                                ),
                                child: Text(
                                  '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold, 
                          fontSize: 15,
                          color: unreadCount > 0 ? AppTheme.accentColor(context) : AppTheme.textColor(context),
                        ),
                      ),
                    ),
                    if (isPinned) const Icon(Icons.push_pin, size: 16, color: Colors.orange),
                  ],
                ),
                if (chat.serviceTitle != null)
                  Text(
                    chat.serviceTitle!,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF00675B).withOpacity(0.7),
                    ),
                  ),
              ],
            ),
            subtitle: Text(
              chat.lastMessage,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
            ),
            trailing: unreadCount > 0
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade700, 
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 6, spreadRadius: 1)
                      ]
                    ),
                    child: Text(
                      '$unreadCount',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  )
                : null,
          ),
        ),
      ),
    ],
  ),
);
  }
}

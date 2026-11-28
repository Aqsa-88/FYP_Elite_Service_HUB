import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';
import 'models/message.dart';
import 'widgets/animated_button.dart';

class ChatScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final String? receiverImage;
  final String? serviceId; // Optional: Link chat to a specific service
  final String? serviceTitle; // Optional: Service Name for display

  const ChatScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    this.receiverImage,
    this.serviceId,
    this.serviceTitle,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  String? _chatRoomId;
  final ScrollController _scrollController = ScrollController();
  StreamSubscription? _messageSubscription;

  @override
  void initState() {
    super.initState();
    _initChatRoom();
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initChatRoom() async {
    if (widget.receiverId.trim().isEmpty) {
      debugPrint("ChatScreen: receiverId is empty");
      return;
    }
    try {
      final roomId = await _firestoreService.getChatRoomId(
        widget.receiverId, 
        widget.receiverName,
        serviceId: widget.serviceId,
        serviceTitle: widget.serviceTitle,
        serviceImage: widget.receiverImage,
      );
      
      if (mounted) {
        setState(() {
          _chatRoomId = roomId;
        });
        
        // ✅ Initial Mark as Read
        _firestoreService.markAsRead(roomId);

        // ✅ Live Mark as Read: Mark arriving messages as read while screen is open
        _messageSubscription = _firestoreService.getMessages(roomId).listen((messages) {
          if (mounted) {
            final hasUnread = messages.any((m) => m.senderId == widget.receiverId && !m.isRead);
            if (hasUnread) {
              _firestoreService.markAsRead(roomId);
            }
          }
        });
      }
    } catch (e) {
      debugPrint("Error initializing chat: $e");
    }
  }

  void _sendMessage() async {
    debugPrint("Send button pressed");
    final currentUser = FirebaseAuth.instance.currentUser;

    if (_messageController.text.trim().isEmpty) return;
    
    if (_chatRoomId == null) {
       try {
         final roomId = await _firestoreService.getChatRoomId(
            widget.receiverId, 
            widget.receiverName,
            serviceId: widget.serviceId, 
            serviceTitle: widget.serviceTitle,
            serviceImage: widget.receiverImage,
         );
         if (roomId.isNotEmpty) {
            _chatRoomId = roomId;
            _firestoreService.markAsRead(roomId);
         } else {
           return;
         }
       } catch (e) {
         return;
       }
    }
    
    final text = _messageController.text.trim();
    _messageController.clear();

    try {
      await _firestoreService.sendMessage(
        _chatRoomId!, 
        text, 
        widget.receiverId, 
        widget.receiverName
      );
      _firestoreService.markAsRead(_chatRoomId!);
    } catch (e) {
      debugPrint("Error sending message: $e");
      _messageController.text = text;
      if (mounted) {
        if (e.toString().toLowerCase().contains('permission')) {
          _showPermissionErrorDialog();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to send message: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _showPermissionErrorDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Firebase Permission Error"),
        content: const Text(
          "Your app cannot save messages because Firebase Security Rules are blocking it.\n\n"
          "1. Go to Firebase Console > Firestore > Rules\n"
          "2. Allow read/write access (request.auth != null)\n\n"
          "I have created a file 'FIREBASE_RULES_FIX.md' in your project folder with the exact code."
        ),
        actions: [
          TextButton(
             onPressed: () => Navigator.pop(context),
             child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            StreamBuilder<DocumentSnapshot>(
              stream: _firestoreService.getUserStatus(widget.receiverId),
              builder: (context, snapshot) {
                String? currentProfileImage;
                if (snapshot.hasData && snapshot.data!.exists) {
                   final data = snapshot.data!.data() as Map<String, dynamic>?;
                   currentProfileImage = data?['profileImage'];
                }
                
                // Priority: Live Profile Image > Navuated Receiver Image (Service Image) > Person Icon
                final displayImage = currentProfileImage ?? widget.receiverImage;

                return CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFFCAEEEF),
                  backgroundImage: _getProfileImage(displayImage),
                  child: displayImage == null ? const Icon(Icons.person, color: Color(0xFF00675B), size: 18) : null,
                );
              }
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.receiverName,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  StreamBuilder<DocumentSnapshot>(
                    stream: _firestoreService.getUserStatus(widget.receiverId),
                    builder: (context, snapshot) {
                      bool isOnline = false;
                      try {
                        final data = snapshot.data?.data() as Map<String, dynamic>?;
                        isOnline = data?['isOnline'] ?? false;
                      } catch (_) {}
                      
                      return Text(
                        isOnline ? 'Online' : 'Offline',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: isOnline ? Colors.green : Colors.grey,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _chatRoomId == null
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder<List<MessageModel>>(
                    stream: _firestoreService.getMessages(_chatRoomId!),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                         return Center(child: Text("Error: ${snapshot.error}"));
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final messages = snapshot.data ?? [];
                      if (messages.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey[300]),
                              const SizedBox(height: 10),
                              Text("Say Hello! 👋", style: GoogleFonts.poppins(color: Colors.grey)),
                            ],
                          ),
                        );
                      }

                      final currentUser = FirebaseAuth.instance.currentUser;

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        reverse: true, // Show latest messages at the bottom
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMe = message.senderId == currentUser?.uid;
                          
                          // Format Time
                          final date = message.timestamp;
                          final timeStr = "${date.hour}:${date.minute.toString().padLeft(2, '0')}";

                          return _buildMessageBubble(message.text, isMe, timeStr); 
                        },
                      );
                    },
                  ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isMe, String time) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFF00675B) : const Color(0xFFCAEEEF),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(isMe ? 20 : 0),
                bottomRight: Radius.circular(isMe ? 0 : 20),
              ),
            ),
            child: Text(
              text,
              style: GoogleFonts.poppins(
                color: isMe ? Colors.white : Colors.black87,
                fontSize: 14,
              ),
            ),
          ),
          if (time.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
              child: Text(
                time,
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -2),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFCAEEEF).withOpacity(0.5),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: const Color(0xFF00675B).withOpacity(0.3)),
                ),
                child: TextField(
                  controller: _messageController,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    hintStyle: GoogleFonts.poppins(color: Colors.black45, fontSize: 14),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    border: InputBorder.none,
                    prefixIcon: const Icon(Icons.emoji_emotions_outlined, color: Colors.grey),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF00675B),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00675B).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.send, color: Colors.white, size: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider? _getProfileImage(String? imageSource) {
    if (imageSource == null || imageSource.isEmpty) return null;
    try {
      if (imageSource.length > 200 && !imageSource.startsWith('http')) {
        return MemoryImage(base64Decode(imageSource));
      }
    } catch (_) {}
    if (imageSource.startsWith('http')) {
      return NetworkImage(imageSource);
    }
    return AssetImage(imageSource);
  }
}

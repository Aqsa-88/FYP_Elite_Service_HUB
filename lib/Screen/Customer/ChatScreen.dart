// lib/screens/chat_screen.dart
import 'package:flutter/material.dart';

// Represents a single message in the chat
class ChatMessage {
  final String text;
  final String time;
  final bool isMe; // True if message is from the current user
  final bool isVoice; // True if it's a voice message (placeholder)

  const ChatMessage({
    required this.text,
    required this.time,
    this.isMe = false,
    this.isVoice = false,
  });
}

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
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [
    const ChatMessage(
      text: 'Hello! How can I help you with your booking?',
      time: '02:30 PM',
      isMe: false,
    ),
    const ChatMessage(
      text: 'Hy , How are you,\nI have a question about house rental service.',
      time: '05:03 AM',
      isMe: true,
    ),
    // Adding a placeholder for a voice message as seen in the image
    const ChatMessage(
      text: '0:32', // Placeholder for voice duration
      time: '06:35 AM',
      isMe: true,
      isVoice: true,
    ),
    const ChatMessage(
      text: 'Hello! How can I help you with your booking?',
      time: '10:00 AM',
      isMe: false,
    ),
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _handleSend() {
    if (_messageController.text.trim().isNotEmpty) {
      setState(() {
        _messages.add(
          ChatMessage(
            text: _messageController.text.trim(),
            time:
                '${TimeOfDay.now().hourOfPeriod}:${TimeOfDay.now().minute.toString().padLeft(2, '0')} ${TimeOfDay.now().period == DayPeriod.am ? 'AM' : 'PM'}',
            isMe: true,
          ),
        );
      });
      _messageController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF), // Light blue background
      appBar: AppBar(
        backgroundColor: Colors.white, // White AppBar as per image
        elevation: 1, // Subtle shadow for AppBar
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.providerName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: Colors.black,
              ),
            ),
            Text(
              widget.providerCategory,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              reverse: true, // To show latest messages at the bottom
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message =
                    _messages[_messages.length -
                        1 -
                        index]; // Display in correct order
                return Align(
                  alignment: message.isMe
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    margin: const EdgeInsets.symmetric(vertical: 4.0),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7,
                    ),
                    // Max width for chat bubble
                    decoration: BoxDecoration(
                      color: message.isMe
                          ? const Color(
                              0xFF76CFD2,
                            ) // Darker blue/green for user's messages
                          : Colors.white, // White for other's messages
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(15),
                        topRight: const Radius.circular(15),
                        bottomLeft: message.isMe
                            ? const Radius.circular(15)
                            : const Radius.circular(0),
                        bottomRight: message.isMe
                            ? const Radius.circular(0)
                            : const Radius.circular(15),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: message.isMe
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        if (message.isVoice) // Render voice message UI
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            // Make row only as big as children
                            children: [
                              Icon(
                                Icons.play_arrow,
                                color: message.isMe
                                    ? Colors.black
                                    : Colors.black, // Play icon color
                              ),
                              const SizedBox(width: 5),
                              Text(
                                message.text, // Display duration
                                style: TextStyle(
                                  color: message.isMe
                                      ? Colors.black
                                      : Colors.black, // Text color
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            message.text,
                            style: TextStyle(
                              color: message.isMe
                                  ? Colors.black
                                  : Colors.black, // Text color for messages
                            ),
                          ),
                        const SizedBox(height: 4.0),
                        Text(
                          message.time,
                          style: TextStyle(
                            fontSize: 10,
                            color: message.isMe
                                ? Colors.black54
                                : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Input Area
          Container(
            padding: const EdgeInsets.all(8.0),
            color: Colors.white, // White background for input area
            child: Column(
              children: [
                // Attachment Icons Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildAttachmentIcon(Icons.image, 'Gallery'),
                    _buildAttachmentIcon(Icons.camera_alt, 'Camera'),
                    _buildAttachmentIcon(Icons.location_on, 'Location'),
                    _buildAttachmentIcon(Icons.folder, 'Documents'),
                  ],
                ),
                const SizedBox(height: 8.0),
                // Message TextField and Send Button
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: 'Type your message.....',
                          filled: true,
                          fillColor: const Color(0xFFF0F0F0),
                          // Light grey fill for input field
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25.0),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    // Microphone Icon
                    GestureDetector(
                      onTap: () {
                        // Implement voice recording functionality
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Voice recording... (Not implemented)',
                            ),
                          ),
                        );
                      },
                      child: CircleAvatar(
                        radius: 25,
                        backgroundColor: const Color(0xFF76CFD2),
                        // Button color
                        child: const Icon(Icons.mic, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    // Send Button
                    GestureDetector(
                      onTap: _handleSend,
                      child: CircleAvatar(
                        radius: 25,
                        backgroundColor: const Color(0xFF76CFD2),
                        // Button color
                        child: const Icon(Icons.send, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentIcon(IconData icon, String label) {
    return Column(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: const Color(0xFFF0F0F0), // Light grey background
          child: Icon(icon, size: 20, color: Colors.grey[700]),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}

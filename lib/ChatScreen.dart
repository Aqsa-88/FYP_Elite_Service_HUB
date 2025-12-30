import 'package:flutter/material.dart';

class ChatScreen extends StatefulWidget {
  // Arguments through data receive karne ke liye
  final String providerName;
  final String providerCategory;
  final String? imagePath;

  const ChatScreen({
    Key? key,
    required this.providerName,
    required this.providerCategory,
    this.imagePath,
  }) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isWriting = false;
  bool _isRecording = false;

  // Messages List
  final List<Map<String, dynamic>> _messages = [
    {'text': 'Hi! How can I help you today?', 'isMe': false, 'time': '10:00 AM', 'status': 'read'},
  ];

  void _handleSend() {
    if (_messageController.text.trim().isNotEmpty) {
      final now = DateTime.now();
      setState(() {
        _messages.add({
          'text': _messageController.text.trim(),
          'isMe': true,
          'time': "${now.hour}:${now.minute.toString().padLeft(2, '0')}",
          'status': 'sent', // Initial status
        });
        _messageController.clear();
        _isWriting = false;
      });

      // WhatsApp style logic: Sent se Delivered/Read change hona
      _simulateStatusChange(_messages.length - 1);
      _scrollToBottom();
    }
  }

  void _simulateStatusChange(int index) {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) setState(() => _messages[index]['status'] = 'delivered');
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _messages[index]['status'] = 'read');
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      _scrollController.animateTo(0.0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // WhatsApp Signature Background Color
      backgroundColor: const Color(0xFFE5DDD5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54), // WhatsApp Green
        leadingWidth: 80,
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          child: Row(
            children: [
              const SizedBox(width: 8),
              const Icon(Icons.arrow_back, color: Colors.white, size: 22),
              CircleAvatar(
                radius: 18,
                backgroundImage: widget.imagePath != null ? AssetImage(widget.imagePath!) : null,
                child: widget.imagePath == null ? const Icon(Icons.person) : null,
              ),
            ],
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.providerName, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
            const Text("online", style: TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              reverse: true,
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[_messages.length - 1 - index];
                return _buildChatBubble(msg);
              },
            ),
          ),
          if (_isRecording) _buildRecordingUI(),
          _buildInputBar(),
        ],
      ),
    );
  }

  // Bubble with WhatsApp "Tail" Logic
  Widget _buildChatBubble(Map<String, dynamic> msg) {
    bool isMe = msg['isMe'];
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFDCF8C6) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: isMe ? const Radius.circular(12) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(12),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(msg['text'], style: const TextStyle(fontSize: 15, color: Colors.black)),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(msg['time'], style: const TextStyle(fontSize: 10, color: Colors.black54)),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  _buildStatusIcon(msg['status']),
                ]
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon(String status) {
    if (status == 'sent') return const Icon(Icons.done, size: 14, color: Colors.grey);
    if (status == 'delivered') return const Icon(Icons.done_all, size: 14, color: Colors.grey);
    return const Icon(Icons.done_all, size: 14, color: Colors.blue); // Read
  }

  Widget _buildRecordingUI() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: Colors.white,
      child: Row(
        children: const [
          Icon(Icons.mic, color: Colors.red),
          SizedBox(width: 10),
          Text("Recording Audio...", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.all(8),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(color: const Color(0xFFF0F0F0), borderRadius: BorderRadius.circular(25)),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.grey), onPressed: () {}),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      onChanged: (v) => setState(() => _isWriting = v.trim().isNotEmpty),
                      decoration: const InputDecoration(hintText: "Message", border: InputBorder.none),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.attach_file, color: Colors.grey), onPressed: _showAttachmentMenu),
                ],
              ),
            ),
          ),
          const SizedBox(width: 5),
          GestureDetector(
            onLongPress: () => setState(() => _isRecording = true),
            onLongPressUp: () => setState(() => _isRecording = false),
            onTap: _isWriting ? _handleSend : null,
            child: CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFF128C7E),
              child: Icon(_isWriting ? Icons.send : Icons.mic, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: 200,
        margin: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: GridView.count(
          crossAxisCount: 3,
          padding: const EdgeInsets.all(20),
          children: [
            _actionIcon(Icons.image, Colors.purple, "Gallery"),
            _actionIcon(Icons.camera_alt, Colors.pink, "Camera"),
            _actionIcon(Icons.insert_drive_file, Colors.indigo, "Document"),
          ],
        ),
      ),
    );
  }

  Widget _actionIcon(IconData icon, Color color, String text) {
    return Column(
      children: [
        CircleAvatar(radius: 25, backgroundColor: color, child: Icon(icon, color: Colors.white)),
        const SizedBox(height: 5),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
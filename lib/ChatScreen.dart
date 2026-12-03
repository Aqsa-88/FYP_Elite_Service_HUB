import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/firestore_service.dart';
import 'models/message.dart';
import 'theme/app_theme.dart';
import 'utils/image_utils.dart';
import 'widgets/whatsapp_chat_dialogs.dart';
import 'widgets/whatsapp_chat_widgets.dart';

class ChatScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final String? receiverImage;
  final String? serviceId;
  final String? serviceTitle;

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
  final ImagePicker _picker = ImagePicker();
  final ScrollController _scrollController = ScrollController();

  String? _chatRoomId;
  bool _initFailed = false;
  String? _initError;
  String? _liveReceiverImage;
  StreamSubscription? _messageSubscription;
  bool _sendingAttachment = false;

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

  Future<String?> _ensureChatRoom() async {
    if (_chatRoomId != null && _chatRoomId!.isNotEmpty) return _chatRoomId;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (widget.receiverId.trim().isEmpty || widget.receiverId.trim() == currentUid) {
      return null;
    }
    final roomId = await _firestoreService.getChatRoomId(
      widget.receiverId,
      widget.receiverName,
      serviceId: widget.serviceId,
      serviceTitle: widget.serviceTitle,
      serviceImage: widget.receiverImage,
    );
    if (roomId.isNotEmpty && mounted) {
      setState(() => _chatRoomId = roomId);
    }
    return roomId.isNotEmpty ? roomId : null;
  }

  void _initChatRoom() async {
    try {
      final roomId = await _ensureChatRoom();
      if (!mounted) return;
      if (roomId == null) {
        setState(() {
          _initFailed = true;
          _initError = 'Cannot open chat with this account.';
        });
        return;
      }
      _firestoreService.markAsRead(roomId);
      _messageSubscription = _firestoreService.getMessages(roomId).listen((messages) {
        if (mounted) {
          final hasUnread = messages.any((m) => m.senderId == widget.receiverId && !m.isRead);
          if (hasUnread) {
            _firestoreService.markAsRead(roomId);
          }
        }
      });
    } catch (e) {
      debugPrint("Error initializing chat: $e");
      if (mounted) {
        setState(() {
          _initFailed = true;
          _initError = 'Unable to open chat right now.';
        });
      }
    }
  }

  Future<void> _sendPayload({
    required String text,
    String messageType = 'text',
    String? mediaBase64,
    String? fileName,
    int? fileSizeBytes,
    double? latitude,
    double? longitude,
    String? locationLabel,
    bool restoreTextOnFailure = false,
  }) async {
    try {
      final roomId = await _ensureChatRoom();
      if (roomId == null) return;
      await _firestoreService.sendMessage(
        roomId,
        text,
        widget.receiverId,
        widget.receiverName,
        messageType: messageType,
        mediaBase64: mediaBase64,
        fileName: fileName,
        fileSizeBytes: fileSizeBytes,
        latitude: latitude,
        longitude: longitude,
        locationLabel: locationLabel,
      );
      _firestoreService.markAsRead(roomId);
    } catch (e) {
      if (restoreTextOnFailure) _messageController.text = text;
      if (!mounted) return;
      if (e.toString().toLowerCase().contains('permission')) {
        _showPermissionErrorDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to send: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    _sendPayload(text: text, restoreTextOnFailure: true);
  }

  Future<void> _pickAndSendImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 65,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 500 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Photo exceeds 500 KB limit. Choose a smaller photo.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
      if (mounted) setState(() => _sendingAttachment = true);
      await _sendPayload(
        text: 'Shared a photo',
        messageType: 'image',
        mediaBase64: base64Encode(bytes),
        fileName: picked.name,
        fileSizeBytes: bytes.length,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to send photo: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingAttachment = false);
    }
  }

  Future<void> _shareDocument() async {
    final doc = await WhatsAppDocumentDialog.show(context);
    if (doc == null) return;
    setState(() => _sendingAttachment = true);
    try {
      await _sendPayload(
        text: doc.contentText,
        messageType: 'document',
        mediaBase64: doc.imageBase64,
        fileName: doc.fileName,
        fileSizeBytes: doc.fileSizeBytes,
      );
    } finally {
      if (mounted) setState(() => _sendingAttachment = false);
    }
  }

  Future<void> _shareLocation() async {
    final loc = await WhatsAppLocationDialog.show(context);
    if (loc == null) return;
    await _sendPayload(
      text: loc.label,
      messageType: 'location',
      locationLabel: loc.label,
      latitude: loc.latitude,
      longitude: loc.longitude,
    );
  }

  Future<void> _startVoiceCall() async {
    final durationSecs = await WhatsAppVoiceCallDialog.show(
      context,
      receiverName: widget.receiverName,
      receiverImage: _liveReceiverImage ?? widget.receiverImage,
    );
    if (durationSecs == null) return;
    final mins = (durationSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (durationSecs % 60).toString().padLeft(2, '0');
    final label = durationSecs > 0
        ? 'Voice Call • $mins:$secs'
        : 'Cancelled Voice Call';
    await _sendPayload(text: label, messageType: 'call');
  }

  void _openAttachmentSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => WhatsAppAttachmentSheet(
        onPickGallery: () => _pickAndSendImage(ImageSource.gallery),
        onPickCamera: () => _pickAndSendImage(ImageSource.camera),
        onShareDocument: _shareDocument,
        onShareLocation: _shareLocation,
      ),
    );
  }

  void _showPermissionErrorDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Unable to Send Message"),
        content: const Text(
          "Your message could not be delivered due to account permissions or network restrictions.",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK")),
        ],
      ),
    );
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
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: fgColor),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: StreamBuilder<DocumentSnapshot>(
          stream: widget.receiverId.trim().isEmpty
              ? const Stream.empty()
              : _firestoreService.getUserStatus(widget.receiverId),
          builder: (context, snapshot) {
            final data = snapshot.data?.data() as Map<String, dynamic>?;
            final isOnline = data?['isOnline'] == true;
            final lastSeen = data?['lastSeen'];
            final currentProfileImage = data?['profileImage']?.toString();
            final displayImage = currentProfileImage ?? widget.receiverImage;
            _liveReceiverImage = displayImage;
            final statusText = ChatFormatters.formatLastSeen(isOnline, lastSeen);

            return Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: const Color(0xFFCAEEEF),
                      backgroundImage: ImageUtils.safeImageProvider(displayImage),
                      child: ImageUtils.safeImageProvider(displayImage) == null
                          ? const Icon(Icons.person, color: Color(0xFF00675B), size: 19)
                          : null,
                    ),
                    if (isOnline)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.8),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.receiverName,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: fgColor,
                        ),
                      ),
                      Text(
                        statusText,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: isOnline ? FontWeight.w600 : FontWeight.normal,
                          color: isOnline ? const Color(0xFF16A34A) : AppTheme.mutedTextColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Voice Call',
            onPressed: _startVoiceCall,
            icon: const Icon(Icons.call_rounded, color: Color(0xFF00675B)),
          ),
          IconButton(
            tooltip: 'Share Location',
            onPressed: _shareLocation,
            icon: Icon(Icons.location_on_outlined, color: fgColor),
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.serviceTitle != null && widget.serviceTitle!.trim().isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              color: const Color(0xFF00675B).withValues(alpha: 0.08),
              child: Text(
                'Service: ${widget.serviceTitle}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF00675B),
                ),
              ),
            ),
          if (_sendingAttachment) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _initFailed
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, size: 44, color: Colors.grey[500]),
                          const SizedBox(height: 10),
                          Text(
                            _initError ?? 'Unable to open chat.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Go Back'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _chatRoomId == null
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
                              Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey[350]),
                              const SizedBox(height: 10),
                              Text("Say Hello! Share photos, docs, or location.", style: GoogleFonts.poppins(color: Colors.grey)),
                            ],
                          ),
                        );
                      }

                      final currentUid = FirebaseAuth.instance.currentUser?.uid;
                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(14),
                        reverse: true,
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          final isMe = msg.senderId == currentUid;
                          final showDateChip = index == messages.length - 1 ||
                              ChatFormatters.formatDateHeader(messages[index + 1].timestamp) !=
                                  ChatFormatters.formatDateHeader(msg.timestamp);

                          return Column(
                            children: [
                              if (showDateChip)
                                Container(
                                  margin: const EdgeInsets.symmetric(vertical: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.chipBgColor(context),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    ChatFormatters.formatDateHeader(msg.timestamp),
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.mutedTextColor(context),
                                    ),
                                  ),
                                ),
                              WhatsAppMessageBubble(message: msg, isMe: isMe),
                            ],
                          );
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

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
                  color: AppTheme.canvasColor(context),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppTheme.accentColor(context).withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Attach Photo, Document, or Location',
                      icon: Icon(Icons.attach_file_rounded, color: AppTheme.mutedTextColor(context)),
                      onPressed: _openAttachmentSheet,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        style: GoogleFonts.poppins(fontSize: 14, color: AppTheme.textColor(context)),
                        decoration: InputDecoration(
                          hintText: 'Message...',
                          hintStyle: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context), fontSize: 14),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Quick Camera Photo',
                      icon: Icon(Icons.camera_alt_outlined, color: AppTheme.mutedTextColor(context), size: 21),
                      onPressed: () => _pickAndSendImage(ImageSource.camera),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFF00675B),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send_rounded, color: Colors.white, size: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

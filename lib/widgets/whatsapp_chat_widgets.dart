import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/message.dart';
import '../theme/app_theme.dart';
import '../utils/image_utils.dart';

/// Pure formatting helpers for WhatsApp-style chat status, ticks, timestamps, and attachments.
class ChatFormatters {
  static String formatLastSeen(
    bool isOnline,
    dynamic rawLastSeen, {
    DateTime? now,
  }) {
    if (isOnline) return 'Online';
    DateTime? seen;
    if (rawLastSeen is Timestamp) {
      seen = rawLastSeen.toDate();
    } else if (rawLastSeen is DateTime) {
      seen = rawLastSeen;
    } else if (rawLastSeen is String) {
      seen = DateTime.tryParse(rawLastSeen);
    }
    if (seen == null) return 'Offline';

    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final seenDay = DateTime(seen.year, seen.month, seen.day);
    final timeStr = DateFormat('h:mm a').format(seen);

    if (seenDay == today) return 'Last seen today at $timeStr';
    if (today.difference(seenDay).inDays == 1) return 'Last seen yesterday at $timeStr';
    return 'Last seen ${DateFormat('dd MMM').format(seen)} at $timeStr';
  }

  static String formatDateHeader(DateTime dt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    if (day == today) return 'Today';
    if (today.difference(day).inDays == 1) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(dt);
  }

  static String formatMessageTime(DateTime dt) => DateFormat('h:mm a').format(dt);

  static String formatFileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return 'Document';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String buildMapsUrl(double? lat, double? lng, String fallbackLabel) {
    if (lat != null && lng != null) {
      return 'https://maps.google.com/?q=$lat,$lng';
    }
    final q = Uri.encodeComponent(fallbackLabel);
    return 'https://maps.google.com/?q=$q';
  }
}

/// WhatsApp-style chat message bubble supporting text, photos, documents, locations, calls & read ticks.
class WhatsAppMessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const WhatsAppMessageBubble({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    if (message.messageType == 'call') {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.chipBgColor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.call_rounded, size: 15, color: Color(0xFF00675B)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${message.text} • ${ChatFormatters.formatMessageTime(message.timestamp)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final bubbleBg = isMe ? const Color(0xFF00675B) : AppTheme.mintSurfaceColor(context);
    final fg = isMe ? Colors.white : AppTheme.textColor(context);
    final subFg = isMe ? Colors.white70 : AppTheme.mutedTextColor(context);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: message.text));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Message copied'), duration: Duration(seconds: 1)),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 7),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76,
          ),
          decoration: BoxDecoration(
            color: bubbleBg,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isMe ? 18 : 2),
              bottomRight: Radius.circular(isMe ? 2 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.messageType == 'image' &&
                  message.mediaBase64 != null &&
                  message.mediaBase64!.isNotEmpty)
                _ImagePayload(message: message, fg: fg)
              else if (message.messageType == 'document')
                _DocumentPayload(message: message, isMe: isMe, fg: fg, subFg: subFg)
              else if (message.messageType == 'location')
                _LocationPayload(message: message, isMe: isMe, fg: fg, subFg: subFg)
              else
                Text(
                  message.text,
                  style: GoogleFonts.poppins(color: fg, fontSize: 13.5),
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    ChatFormatters.formatMessageTime(message.timestamp),
                    style: GoogleFonts.poppins(fontSize: 10, color: subFg),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.done_all_rounded,
                      size: 14.5,
                      color: message.isRead ? const Color(0xFF38BDF8) : Colors.white60,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePayload extends StatelessWidget {
  final MessageModel message;
  final Color fg;

  const _ImagePayload({required this.message, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.black,
              insetPadding: const EdgeInsets.all(12),
              child: Stack(
                children: [
                  InteractiveViewer(
                    child: Center(
                      child: ImageUtils.buildImage(message.mediaBase64, fit: BoxFit.contain),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ImageUtils.buildImage(
              message.mediaBase64,
              width: 230,
              height: 180,
              fit: BoxFit.cover,
            ),
          ),
        ),
        if (message.text.trim().isNotEmpty && message.text != 'Shared a photo') ...[
          const SizedBox(height: 6),
          Text(message.text, style: GoogleFonts.poppins(color: fg, fontSize: 13)),
        ],
      ],
    );
  }
}

class _DocumentPayload extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final Color fg;
  final Color subFg;

  const _DocumentPayload({
    required this.message,
    required this.isMe,
    required this.fg,
    required this.subFg,
  });

  @override
  Widget build(BuildContext context) {
    final title = message.fileName?.trim().isNotEmpty == true
        ? message.fileName!
        : 'Shared Document';
    final hasImage = message.mediaBase64 != null && message.mediaBase64!.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.description_rounded, color: Color(0xFF00675B)),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16))),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasImage)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ImageUtils.buildImage(message.mediaBase64, fit: BoxFit.contain),
                  )
                else
                  SelectableText(message.text, style: const TextStyle(fontSize: 13.5)),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: '$title\n${message.text}'));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Document details copied')),
                );
              },
              child: const Text('Copy'),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isMe ? Colors.black12 : AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFB8C00).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                hasImage ? Icons.document_scanner_rounded : Icons.description_rounded,
                color: isMe ? Colors.amber.shade200 : const Color(0xFF00675B),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(color: fg, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    hasImage
                        ? '${ChatFormatters.formatFileSize(message.fileSizeBytes)} • Tap to view'
                        : 'Text / Note Doc • Tap to read',
                    style: GoogleFonts.poppins(color: subFg, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationPayload extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final Color fg;
  final Color subFg;

  const _LocationPayload({
    required this.message,
    required this.isMe,
    required this.fg,
    required this.subFg,
  });

  @override
  Widget build(BuildContext context) {
    final label = message.locationLabel?.isNotEmpty == true
        ? message.locationLabel!
        : message.text;
    final mapsUrl = ChatFormatters.buildMapsUrl(message.latitude, message.longitude, label);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Clipboard.setData(ClipboardData(text: '$label\n$mapsUrl'));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Map link copied: $mapsUrl')),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 225,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isMe ? Colors.black12 : AppTheme.surfaceColor(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isMe ? Colors.white24 : AppTheme.borderColor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 20),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Shared Location',
                        style: GoogleFonts.poppins(color: fg, fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(label, style: GoogleFonts.poppins(color: fg, fontSize: 12.5)),
                if (message.latitude != null && message.longitude != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'GPS: ${message.latitude!.toStringAsFixed(4)}, ${message.longitude!.toStringAsFixed(4)}',
                    style: GoogleFonts.poppins(color: subFg, fontSize: 10.5),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'Tap to copy Google Maps link',
                  style: GoogleFonts.poppins(
                    color: isMe ? Colors.lightBlueAccent.shade100 : const Color(0xFF00675B),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet offering WhatsApp-style attachments: Gallery, Camera, Document, and Location.
class WhatsAppAttachmentSheet extends StatelessWidget {
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback onShareDocument;
  final VoidCallback onShareLocation;

  const WhatsAppAttachmentSheet({
    super.key,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onShareDocument,
    required this.onShareLocation,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _OptionTile(
                icon: Icons.photo_library_rounded,
                label: 'Gallery',
                color: Colors.purple,
                onTap: () {
                  Navigator.pop(context);
                  onPickGallery();
                },
              ),
              _OptionTile(
                icon: Icons.camera_alt_rounded,
                label: 'Camera',
                color: Colors.pink,
                onTap: () {
                  Navigator.pop(context);
                  onPickCamera();
                },
              ),
              _OptionTile(
                icon: Icons.insert_drive_file_rounded,
                label: 'Document',
                color: Colors.indigo,
                onTap: () {
                  Navigator.pop(context);
                  onShareDocument();
                },
              ),
              _OptionTile(
                icon: Icons.location_on_rounded,
                label: 'Location',
                color: Colors.green,
                onTap: () {
                  Navigator.pop(context);
                  onShareLocation();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: color.withValues(alpha: 0.14),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

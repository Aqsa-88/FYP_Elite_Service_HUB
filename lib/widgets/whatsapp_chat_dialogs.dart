import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../utils/image_utils.dart';

/// Location payload returned from [WhatsAppLocationDialog].
class SharedLocationResult {
  final String label;
  final double? latitude;
  final double? longitude;

  const SharedLocationResult({
    required this.label,
    this.latitude,
    this.longitude,
  });
}

/// Document payload returned from [WhatsAppDocumentDialog].
class SharedDocumentResult {
  final String fileName;
  final String contentText;
  final String? imageBase64;
  final int fileSizeBytes;

  const SharedDocumentResult({
    required this.fileName,
    required this.contentText,
    this.imageBase64,
    required this.fileSizeBytes,
  });
}

class WhatsAppLocationDialog {
  static const Map<String, ({double lat, double lng})> _cityPins = {
    'Lahore': (lat: 31.5204, lng: 74.3587),
    'Karachi': (lat: 24.8607, lng: 67.0011),
    'Islamabad': (lat: 33.6844, lng: 73.0479),
    'Rawalpindi': (lat: 33.5651, lng: 73.0169),
    'Faisalabad': (lat: 31.4504, lng: 73.1350),
  };

  static Future<SharedLocationResult?> show(BuildContext context) async {
    final addrCtrl = TextEditingController();
    final latCtrl = TextEditingController();
    final lngCtrl = TextEditingController();
    String? errorMsg;

    final res = await showDialog<SharedLocationResult>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.location_on_rounded, color: Color(0xFF16A34A)),
              const SizedBox(width: 8),
              Text('Share Location', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick City Pin:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _cityPins.entries.map((e) {
                    return ActionChip(
                      label: Text(e.key, style: const TextStyle(fontSize: 11.5)),
                      onPressed: () {
                        setState(() {
                          if (addrCtrl.text.trim().isEmpty) addrCtrl.text = '${e.key}, Pakistan';
                          latCtrl.text = e.value.lat.toString();
                          lngCtrl.text = e.value.lng.toString();
                          errorMsg = null;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addrCtrl,
                  maxLines: 2,
                  onChanged: (_) {
                    if (errorMsg != null) setState(() => errorMsg = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Street Address / Landmark',
                    hintText: 'e.g. House 14, Block C, Gulberg III',
                    errorText: errorMsg,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        decoration: const InputDecoration(
                          labelText: 'Lat (opt)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: lngCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        decoration: const InputDecoration(
                          labelText: 'Lng (opt)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B), foregroundColor: Colors.white),
              onPressed: () {
                final label = addrCtrl.text.trim();
                if (label.isEmpty) {
                  setState(() => errorMsg = 'Please enter an address or pick a city pin.');
                  return;
                }
                Navigator.pop(
                  ctx,
                  SharedLocationResult(
                    label: label,
                    latitude: double.tryParse(latCtrl.text.trim()),
                    longitude: double.tryParse(lngCtrl.text.trim()),
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 15),
              label: const Text('Send Pin'),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      addrCtrl.dispose();
      latCtrl.dispose();
      lngCtrl.dispose();
    });
    return res;
  }
}

class WhatsAppDocumentDialog {
  static Future<SharedDocumentResult?> show(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String? docBase64;
    int docBytes = 0;
    String? errorMsg;

    final res = await showDialog<SharedDocumentResult>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.description_rounded, color: Colors.indigo),
              const SizedBox(width: 8),
              Text('Share Document', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) {
                    if (errorMsg != null) setState(() => errorMsg = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Document Title / Filename',
                    hintText: 'e.g. Repair_Quote.pdf or Inspection_Sheet',
                    errorText: errorMsg,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 900,
                      maxHeight: 900,
                      imageQuality: 65,
                    );
                    if (picked == null) return;
                    final bytes = await picked.readAsBytes();
                    if (bytes.length > 500 * 1024) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('File too large (max 500 KB).')),
                        );
                      }
                      return;
                    }
                    setState(() {
                      docBase64 = base64Encode(bytes);
                      docBytes = bytes.length;
                      if (nameCtrl.text.trim().isEmpty) nameCtrl.text = picked.name;
                      errorMsg = null;
                    });
                  },
                  icon: const Icon(Icons.document_scanner_outlined, size: 17),
                  label: Text(
                    docBase64 == null
                        ? 'Attach Document Scan / Receipt Photo'
                        : 'Attached (${(docBytes / 1024).toStringAsFixed(0)} KB)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Document Summary / Note',
                    hintText: 'Key terms, spare parts list, or invoice note...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B), foregroundColor: Colors.white),
              onPressed: () {
                final title = nameCtrl.text.trim();
                final content = bodyCtrl.text.trim().isNotEmpty ? bodyCtrl.text.trim() : title;
                if (title.isEmpty) {
                  setState(() => errorMsg = 'Please enter a document title or attach a scan.');
                  return;
                }
                Navigator.pop(
                  ctx,
                  SharedDocumentResult(
                    fileName: title,
                    contentText: content,
                    imageBase64: docBase64,
                    fileSizeBytes: docBytes > 0 ? docBytes : content.length,
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 15),
              label: const Text('Send Doc'),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameCtrl.dispose();
      bodyCtrl.dispose();
    });
    return res;
  }
}

/// Interactive WhatsApp-style Voice Call modal with timer, Mute/Speaker controls & auto call log.
class WhatsAppVoiceCallDialog extends StatefulWidget {
  final String receiverName;
  final String? receiverImage;

  const WhatsAppVoiceCallDialog({
    super.key,
    required this.receiverName,
    this.receiverImage,
  });

  static Future<int?> show(
    BuildContext context, {
    required String receiverName,
    String? receiverImage,
  }) {
    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WhatsAppVoiceCallDialog(
        receiverName: receiverName,
        receiverImage: receiverImage,
      ),
    );
  }

  @override
  State<WhatsAppVoiceCallDialog> createState() => _WhatsAppVoiceCallDialogState();
}

class _WhatsAppVoiceCallDialogState extends State<WhatsAppVoiceCallDialog> {
  Timer? _timer;
  int _seconds = 0;
  bool _connected = false;
  bool _muted = false;
  bool _speaker = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (!_connected && t.tick >= 2) {
          _connected = true;
        } else if (_connected) {
          _seconds++;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF042F2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _connected ? _formatDuration(_seconds) : 'Ringing...',
              style: GoogleFonts.poppins(color: const Color(0xFF99F6E4), fontSize: 13.5, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            CircleAvatar(
              radius: 44,
              backgroundColor: const Color(0xFF14B8A6).withValues(alpha: 0.25),
              backgroundImage: ImageUtils.safeImageProvider(widget.receiverImage),
              child: ImageUtils.safeImageProvider(widget.receiverImage) == null
                  ? const Icon(Icons.person, color: Colors.white, size: 40)
                  : null,
            ),
            const SizedBox(height: 14),
            Text(
              widget.receiverName,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'In-App Voice Call',
              style: GoogleFonts.poppins(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: _muted ? Colors.white : Colors.white12,
                  ),
                  onPressed: () => setState(() => _muted = !_muted),
                  icon: Icon(_muted ? Icons.mic_off : Icons.mic, color: _muted ? Colors.black : Colors.white),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppColors.danger, padding: const EdgeInsets.all(14)),
                  onPressed: () => Navigator.pop(context, _connected ? _seconds : 0),
                  icon: const Icon(Icons.call_end_rounded, color: Colors.white, size: 28),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: _speaker ? Colors.white : Colors.white12,
                  ),
                  onPressed: () => setState(() => _speaker = !_speaker),
                  icon: Icon(_speaker ? Icons.volume_up : Icons.volume_down, color: _speaker ? Colors.black : Colors.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

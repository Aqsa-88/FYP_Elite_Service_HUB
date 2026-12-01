import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../utils/image_utils.dart';

/// Modal dialog allowing customers to raise structured disputes or refund requests.
class BookingComplaintDialog extends StatefulWidget {
  final Map<String, dynamic> booking;
  final FirestoreService firestoreService;
  final VoidCallback onSubmitted;

  const BookingComplaintDialog({
    super.key,
    required this.booking,
    required this.firestoreService,
    required this.onSubmitted,
  });

  @override
  State<BookingComplaintDialog> createState() => _BookingComplaintDialogState();
}

class _BookingComplaintDialogState extends State<BookingComplaintDialog> {
  final TextEditingController _reasonCtrl = TextEditingController();
  String _selectedCategory = 'Service Quality Issue';
  String _evidenceBase64 = '';
  bool _requestRefund = false;
  bool _submitting = false;

  static const List<String> _categories = [
    'Service Quality Issue',
    'Provider No-Show / Late',
    'Billing / Overcharged',
    'Damaged Belongings',
    'Unprofessional Behavior',
    'Other Issue',
  ];

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe the issue in detail.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final formattedSubject = _requestRefund
          ? '[REFUND REQUEST] $_selectedCategory'
          : _selectedCategory;
      await widget.firestoreService.submitComplaint(
        bookingId: widget.booking['id']?.toString() ?? '',
        subject: formattedSubject,
        reason: reason,
        providerId: widget.booking['providerId']?.toString() ?? '',
        serviceTitle: widget.booking['title']?.toString() ?? '',
        evidenceImageBase64: _evidenceBase64.isNotEmpty ? _evidenceBase64 : null,
      );
      if (mounted) Navigator.pop(context);
      widget.onSubmitted();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.gavel_rounded, color: Colors.orange, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Raise Dispute / Issue',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dispute Category',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedTextColor(context),
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              isExpanded: true,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              items: _categories
                  .map((cat) => DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 13))))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
            const SizedBox(height: 14),
            Text(
              'Issue Description',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedTextColor(context),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _reasonCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Clearly explain what went wrong and your preferred resolution...',
                hintStyle: TextStyle(fontSize: 12, color: AppTheme.mutedTextColor(context)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _submitting
                      ? null
                      : () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 600,
                            maxHeight: 600,
                            imageQuality: 65,
                          );
                          if (picked != null) {
                            final bytes = await picked.readAsBytes();
                            if (mounted) setState(() => _evidenceBase64 = base64Encode(bytes));
                          }
                        },
                  icon: Icon(_evidenceBase64.isEmpty ? Icons.add_photo_alternate_outlined : Icons.check_circle, size: 16),
                  label: Text(_evidenceBase64.isEmpty ? 'Attach Photo (Optional)' : 'Photo Attached'),
                ),
                if (_evidenceBase64.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ImageUtils.buildImage(_evidenceBase64, width: 38, height: 38, fit: BoxFit.cover),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.warningSurfaceColor(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade300),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  'Request Admin Refund Review',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.warningTextColor(context),
                  ),
                ),
                subtitle: Text(
                  'Admin will mediate and process reversal if valid.',
                  style: TextStyle(fontSize: 11, color: AppTheme.warningSubTextColor(context)),
                ),
                value: _requestRefund,
                onChanged: (val) => setState(() => _requestRefund = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _submitting ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00675B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Submitting...' : 'Submit Dispute', style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

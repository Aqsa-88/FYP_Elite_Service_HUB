import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_button.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_motion.dart';
import '../../services/firestore_service.dart';
import '../../models/complaint.dart';
import '../../utils/image_utils.dart';
import '../../utils/validators.dart';
import 'FeedbackScreen.dart';

class ActiveBookingScreen extends StatefulWidget {
  const ActiveBookingScreen({super.key});

  @override
  State<ActiveBookingScreen> createState() => _ActiveBookingScreenState();
}

class _ActiveBookingScreenState extends State<ActiveBookingScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

  // --- Unified animated delete confirmation popup ---
  void _confirmDelete(String bookingId) async {
    final confirmed = await AppDialogs.confirm(
      context: context,
      title: "Delete Booking",
      message: "Are you sure you want to delete this booking?",
      confirmText: "Yes, Delete",
      cancelText: "No",
      icon: Icons.delete_outline_rounded,
      accentColor: AppColors.danger,
    );
    if (!confirmed) return;
    try {
      await _firestoreService.deleteBooking(bookingId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error deleting booking: $e")));
      }
    }
  }

  // --- Popup logic for View Details ---
  void _showBookingDetails(Map<String, dynamic> booking) {
    AppDialogs.showAnimated(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text("${booking['title'] ?? 'Service Details'}", style: AppTheme.headingStyle(size: 18)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (booking['serviceImage'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _buildImage(booking['serviceImage'].toString()),
                ),
              const SizedBox(height: 14),
              _buildDetailRow("Price", (booking['price'] ?? 'N/A').toString()),
              _buildDetailRow("Status", (booking['bookingStatus'] ?? 'Pending').toString()),
              _buildDetailRow("Location", (booking['location'] ?? 'N/A').toString()),
              const SizedBox(height: 10),
              Text("Description:", style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13.5)),
              Text("${booking['description'] ?? 'No description.'}", style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted)),
            ],
          ),
        ),
        actions: [
          AnimatedButton(
            onPressed: () => Navigator.pop(context),
            text: "Close",
            color: AppColors.primary,
            width: 100,
            height: 38,
            fontSize: 13,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text("$label: ", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13.5)),
          Expanded(child: Text(value, style: GoogleFonts.poppins(fontSize: 13.5, color: AppColors.textMuted))),
        ],
      ),
    );
  }

  // --- Popup logic for Cancel (Cancel Status + Chat with Provider) ---
  void _showCancelAndChatPopup(Map<String, dynamic> booking) {
    AppDialogs.showAnimated(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: const Icon(Icons.event_busy_rounded, color: AppColors.warning, size: 28),
            ),
            const SizedBox(height: 10),
            Text("Cancel Booking", textAlign: TextAlign.center, style: AppTheme.headingStyle(size: 18)),
          ],
        ),
        content: Text(
          "You can cancel this booking immediately or message the provider first.",
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 13.5, color: AppColors.textMuted),
        ),
        actions: [
          Column(
            children: [
              AnimatedButton(
                onPressed: () async {
                  try {
                    await _firestoreService.updateBookingStatus(booking['id'], 'Cancelled');
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Booking cancelled."), backgroundColor: AppColors.warning),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error cancelling booking: $e")),
                      );
                    }
                  }
                },
                text: "Confirm Cancel",
                color: AppColors.danger,
                height: 42,
                fontSize: 13.5,
              ),
              const SizedBox(height: 8),
              AnimatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  Navigator.pushNamed(
                    context,
                    '/ChatScreen',
                    arguments: {
                      'receiverId': booking['providerId']?.toString(),
                      'receiverName': booking['title']?.toString(),
                      'serviceId': booking['serviceId']?.toString(),
                      'receiverImage': booking['serviceImage']?.toString(),
                      'serviceTitle': booking['title']?.toString(),
                    },
                  );
                },
                text: "Chat With Provider",
                color: AppColors.primary,
                height: 42,
                fontSize: 13.5,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRescheduleDialog(Map<String, dynamic> booking) async {
    DateTime? pickedDate;
    String? pickedSlot;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await AppDialogs.showAnimated(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.edit_calendar_rounded, color: AppColors.primary, size: 24),
                const SizedBox(width: 8),
                Text('Reschedule Booking', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select a new date and time for "${booking['title'] ?? 'Service'}":',
                    style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: pickedDate ?? today,
                        firstDate: today,
                        lastDate: today.add(const Duration(days: 90)),
                      );
                      if (picked != null) {
                        setDialogState(() => pickedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            pickedDate == null ? 'Choose Date' : DateFormat('dd MMM yyyy').format(pickedDate!),
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: pickedDate == null ? FontWeight.normal : FontWeight.w600,
                              color: pickedDate == null ? Colors.grey.shade600 : Colors.black87,
                            ),
                          ),
                          const Icon(Icons.calendar_month, color: AppColors.primary, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Select Slot:', style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: AppValidators.standardHourlySlots.map((slot) {
                      final selected = pickedSlot == slot;
                      return ChoiceChip(
                        label: Text(slot, style: GoogleFonts.poppins(fontSize: 11, color: selected ? Colors.white : Colors.black87)),
                        selected: selected,
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.grey.shade100,
                        onSelected: (val) {
                          if (val) setDialogState(() => pickedSlot = slot);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: (pickedDate == null || pickedSlot == null)
                    ? null
                    : () async {
                        final slotDateTime = AppValidators.parseSlotDateTime(pickedDate!, pickedSlot!);
                        if (slotDateTime == null || !AppValidators.isFutureSlot(slotDateTime)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please select a future slot.'), backgroundColor: Colors.orange),
                          );
                          return;
                        }

                        final newDateStr = DateFormat('dd MMM yyyy').format(pickedDate!);
                        try {
                          await _firestoreService.rescheduleBooking(
                            bookingId: booking['id']?.toString() ?? '',
                            newDate: newDateStr,
                            newTimeSlot: pickedSlot!,
                            serviceTitle: booking['title']?.toString() ?? 'Service',
                            providerId: booking['providerId']?.toString(),
                          );
                          if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Booking rescheduled to $newDateStr at $pickedSlot.'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        } catch (e) {
                          if (dialogCtx.mounted) {
                            ScaffoldMessenger.of(dialogCtx).showSnackBar(
                              SnackBar(content: Text('Failed to reschedule: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                child: Text('Confirm Reschedule', style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: AppTheme.buildAppBar(
        context,
        title: "Active Bookings",
        actions: [
          IconButton(
            tooltip: 'My Complaints',
            icon: const Icon(Icons.report_problem_outlined, color: AppColors.primary),
            onPressed: _showMyComplaintsSheet,
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _firestoreService.getBookings(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final bookings = snapshot.data ?? [];

          if (bookings.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 58, color: Colors.grey[300]),
                    const SizedBox(height: 14),
                    Text(
                      "No bookings found",
                      style: GoogleFonts.poppins(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Explore trusted providers and schedule your first service.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: Colors.grey[600], fontSize: 12.5),
                    ),
                    const SizedBox(height: 18),
                    AnimatedButton(
                      onPressed: () => Navigator.pushNamed(context, '/ListingScreen'),
                      text: "Browse Services",
                      color: AppColors.primary,
                      width: 190,
                      height: 42,
                      fontSize: 13.5,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              return AppFadeSlideIn(
                index: index,
                child: _buildBookingCard(booking),
              );
            },
          );
        }
      ),
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> booking) {
    final status = booking['bookingStatus'] ?? 'Pending';
    final imageStr = booking['serviceImage'] ?? '';
    
    return Card(
      elevation: 4,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImage(imageStr),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              booking['title']?.toString() ?? 'Service',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: (status == 'Active' || status == 'Confirmed' || status == 'Completed')
                                  ? Colors.green.withOpacity(0.1)
                                  : (status == 'Cancelled' ? Colors.red.withOpacity(0.1) : Colors.orange.withOpacity(0.1)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              status.toString(),
                              style: GoogleFonts.poppins(
                                color: (status == 'Active' || status == 'Confirmed' || status == 'Completed')
                                    ? Colors.green
                                    : (status == 'Cancelled' ? Colors.red : Colors.orange),
                                fontWeight: FontWeight.bold,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppValidators.formatPkr((booking['price'] ?? '').toString()),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(color: const Color(0xFF00675B), fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      if (booking['scheduledDate'] != null)
                        Text(
                          "Schedule: ${booking['scheduledDate']} ${booking['scheduledTime'] ?? ''}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(color: Colors.black87, fontSize: 11.5),
                        ),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              "${booking['location'] ?? 'Location'}", 
                              style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10.0),
              child: Divider(),
            ),
            Text(
              "${booking['description'] ?? 'No description available.'}", 
              maxLines: 2, 
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (status == 'Pending') ...[
                    AnimatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/PaymentScreen', arguments: {
                          'bookingId': booking['id'],
                          'title': booking['title'],
                          'price': booking['price'],
                          'providerId': booking['providerId'],
                        });
                      },
                      text: "Pay Now",
                      color: const Color(0xFF00675B),
                      width: 114,
                      height: 38,
                      fontSize: 12.5,
                    ),
                    AnimatedButton(
                      onPressed: () => _showRescheduleDialog(booking),
                      text: "Reschedule",
                      color: Colors.teal.shade700,
                      width: 104,
                      height: 38,
                      fontSize: 12.5,
                    ),
                    AnimatedButton(
                      onPressed: () => _showCancelAndChatPopup(booking),
                      text: "Cancel",
                      color: Colors.orange[700]!,
                      width: 92,
                      height: 38,
                      fontSize: 12.5,
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: Icon(Icons.delete_outline, color: Colors.red[400]),
                      onPressed: () => _confirmDelete(booking['id']),
                    ),
                  ],
                  if (status == 'Active' || status == 'Confirmed') ...[
                    AnimatedButton(
                      onPressed: () => _showBookingDetails(booking),
                      text: "View Details",
                      color: const Color(0xFF00675B),
                      width: 118,
                      height: 38,
                      fontSize: 12.5,
                    ),
                    AnimatedButton(
                      onPressed: () => _showRescheduleDialog(booking),
                      text: "Reschedule",
                      color: Colors.teal.shade700,
                      width: 104,
                      height: 38,
                      fontSize: 12.5,
                    ),
                    AnimatedButton(
                      onPressed: () => _showCancelAndChatPopup(booking),
                      text: "Cancel",
                      color: Colors.orange[400]!,
                      width: 92,
                      height: 38,
                      fontSize: 12.5,
                    ),
                    IconButton(
                      tooltip: 'Report Issue',
                      icon: const Icon(Icons.flag_outlined, color: Colors.red),
                      onPressed: () => _showComplaintDialog(booking),
                    ),
                  ],
                  if (status == 'Completed') ...[
                    AnimatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FeedbackScreen(
                              transactionTitle: booking['title']?.toString() ?? 'Service',
                              bookingId: booking['id']?.toString(),
                            ),
                          ),
                        );
                      },
                      text: "Leave Feedback",
                      color: const Color(0xFF00675B),
                      width: 142,
                      height: 38,
                      fontSize: 12.5,
                    ),
                    IconButton(
                      tooltip: 'Report Issue',
                      icon: const Icon(Icons.flag_outlined, color: Colors.red),
                      onPressed: () => _showComplaintDialog(booking),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showComplaintDialog(Map<String, dynamic> booking) {
    AppDialogs.showAnimated(
      context: context,
      builder: (_) => _ComplaintDialog(
        booking: booking,
        firestoreService: _firestoreService,
        onSubmitted: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Complaint submitted to Admin.'),
                backgroundColor: Colors.green,
              ),
            );
          }
        },
      ),
    );
  }

  void _showMyComplaintsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Complaints & Disputes', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
              const Divider(),
              Expanded(
                child: StreamBuilder<List<Complaint>>(
                  stream: _firestoreService.getMyComplaints(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                      return Center(child: Text('No complaints submitted.', style: GoogleFonts.poppins(color: Colors.grey)));
                    }
                    return ListView.builder(
                      controller: scrollCtrl,
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final c = items[i];
                        final resolved = c.status.toLowerCase() == 'resolved';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(c.subject, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (c.serviceTitle != null && c.serviceTitle!.isNotEmpty)
                                  Text('Service: ${c.serviceTitle}', style: const TextStyle(fontSize: 12)),
                                Text(c.reason, style: const TextStyle(fontSize: 12.5)),
                                if (c.adminResponse != null && c.adminResponse!.trim().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      'Admin Response: ${c.adminResponse}',
                                      style: const TextStyle(color: Color(0xFF00675B), fontWeight: FontWeight.w600, fontSize: 12),
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: resolved ? Colors.green.withValues(alpha: 0.12) : Colors.orange.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                c.status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: resolved ? Colors.green : Colors.orange.shade800,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String imageSource) {
    return ImageUtils.buildImage(
      imageSource,
      width: 90,
      height: 90,
      fallback: Container(
        color: Colors.grey[200],
        width: 90,
        height: 90,
        child: const Icon(Icons.image, color: Colors.grey),
      ),
    );
  }
}

class _ComplaintDialog extends StatefulWidget {
  final Map<String, dynamic> booking;
  final FirestoreService firestoreService;
  final VoidCallback onSubmitted;

  const _ComplaintDialog({
    required this.booking,
    required this.firestoreService,
    required this.onSubmitted,
  });

  @override
  State<_ComplaintDialog> createState() => _ComplaintDialogState();
}

class _ComplaintDialogState extends State<_ComplaintDialog> {
  final TextEditingController _subjectCtrl = TextEditingController();
  final TextEditingController _reasonCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final subj = _subjectCtrl.text.trim();
    final reason = _reasonCtrl.text.trim();
    if (subj.isEmpty || reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill both subject and description.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.firestoreService.submitComplaint(
        bookingId: widget.booking['id']?.toString() ?? '',
        subject: subj,
        reason: reason,
        providerId: widget.booking['providerId']?.toString() ?? '',
        serviceTitle: widget.booking['title']?.toString() ?? '',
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Report Issue / Dispute', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _subjectCtrl,
            decoration: const InputDecoration(labelText: 'Subject (e.g. Late arrival / Poor quality)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Describe the issue'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: _submitting ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00675B)),
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Sending...' : 'Submit', style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

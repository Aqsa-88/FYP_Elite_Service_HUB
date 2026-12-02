import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_button.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_motion.dart';
import '../../services/firestore_service.dart';
import '../../services/job_lifecycle_service.dart';
import '../../utils/app_strings.dart';
import '../../widgets/complaint_dialog.dart';
import '../../widgets/job_tracking_widgets.dart';
import '../../widgets/booking_invoice_sheet.dart';
import '../../widgets/promo_wallet_widgets.dart';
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
  final JobLifecycleService _jobService = JobLifecycleService();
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
                        color: AppTheme.canvasColor(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderColor(context)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            pickedDate == null ? 'Choose Date' : DateFormat('dd MMM yyyy').format(pickedDate!),
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: pickedDate == null ? FontWeight.normal : FontWeight.w600,
                              color: pickedDate == null ? AppTheme.mutedTextColor(context) : AppTheme.textColor(context),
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
                        label: Text(slot, style: GoogleFonts.poppins(fontSize: 11, color: selected ? Colors.white : AppTheme.textColor(context))),
                        selected: selected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppTheme.chipBgColor(context),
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
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(
        context,
        title: "Active Bookings",
        actions: [
          IconButton(
            tooltip: 'My Complaints',
            icon: Icon(Icons.report_problem_outlined, color: AppTheme.accentColor(context)),
            onPressed: _showMyComplaintsSheet,
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _firestoreService.getBookings(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) return const AppSkeletonList(count: 4, cardHeight: 148);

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
                      context.tx("No bookings found"),
                      style: GoogleFonts.poppins(color: AppTheme.textColor(context), fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Explore trusted providers and schedule your first service.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context), fontSize: 12.5),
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
      color: AppTheme.surfaceColor(context),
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
                          style: GoogleFonts.poppins(color: AppTheme.textColor(context), fontSize: 11.5),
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
              style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.textColor(context)),
            ),
            JobStageTimeline(booking: booking),
            CustomerOtpBadge(booking: booking),
            ExtraQuoteBanner(
              booking: booking,
              onRespond: (approved) => _respondExtraQuote(booking['id']?.toString() ?? '', approved),
            ),
            WarrantyBadgeCard(
              booking: booking,
              onClaimRework: () => _showWarrantyReworkDialog(booking),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (status == 'Pending') ...[
                        _cardActionBtn(
                          label: 'Pay Now',
                          color: AppColors.primary,
                          filled: true,
                          onPressed: () {
                            Navigator.pushNamed(context, '/PaymentScreen', arguments: {
                              'bookingId': booking['id'],
                              'title': booking['title'],
                              'price': booking['price'],
                              'providerId': booking['providerId'],
                            });
                          },
                        ),
                        _cardActionBtn(
                          label: 'Reschedule',
                          color: Colors.teal.shade700,
                          onPressed: () => _showRescheduleDialog(booking),
                        ),
                        _cardActionBtn(
                          label: 'Cancel',
                          color: Colors.orange.shade800,
                          onPressed: () => _showCancelAndChatPopup(booking),
                        ),
                        _compactIconBtn(
                          tooltip: 'Delete',
                          icon: Icons.delete_outline,
                          color: Colors.red.shade400,
                          onPressed: () => _confirmDelete(booking['id']),
                        ),
                      ],
                      if (status == 'Active' || status == 'Confirmed') ...[
                        _cardActionBtn(
                          label: 'View Details',
                          color: AppColors.primary,
                          filled: true,
                          onPressed: () => _showBookingDetails(booking),
                        ),
                        _cardActionBtn(
                          label: 'Reschedule',
                          color: Colors.teal.shade700,
                          onPressed: () => _showRescheduleDialog(booking),
                        ),
                        _cardActionBtn(
                          label: 'Invoice',
                          icon: Icons.receipt_long_outlined,
                          color: AppColors.primary,
                          onPressed: () => BookingInvoiceSheet.showFromBooking(context, booking),
                        ),
                        _cardActionBtn(
                          label: 'Cancel',
                          color: Colors.orange.shade700,
                          onPressed: () => _showCancelAndChatPopup(booking),
                        ),
                        _compactIconBtn(
                          tooltip: 'Report Issue',
                          icon: Icons.flag_outlined,
                          color: Colors.red,
                          onPressed: () => _showComplaintDialog(booking),
                        ),
                      ],
                      if (status == 'Completed') ...[
                        _cardActionBtn(
                          label: 'Leave Feedback',
                          color: AppColors.primary,
                          filled: true,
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
                        ),
                        _cardActionBtn(
                          label: 'Tip Pro',
                          icon: Icons.volunteer_activism_outlined,
                          color: Colors.orange.shade800,
                          onPressed: () => showProviderTipDialog(context, booking: booking),
                        ),
                        _cardActionBtn(
                          label: 'Invoice',
                          icon: Icons.receipt_long_outlined,
                          color: AppColors.primary,
                          onPressed: () => BookingInvoiceSheet.showFromBooking(context, booking),
                        ),
                        _compactIconBtn(
                          tooltip: 'Report Issue',
                          icon: Icons.flag_outlined,
                          color: Colors.red,
                          onPressed: () => _showComplaintDialog(booking),
                        ),
                      ],
                      if (status == 'Cancelled')
                        _cardActionBtn(
                          label: 'Find Backup Provider',
                          icon: Icons.swap_horiz_rounded,
                          color: AppColors.primary,
                          onPressed: () => Navigator.pushNamed(context, '/ListingScreen'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardActionBtn({
    required String label,
    required Color color,
    required VoidCallback onPressed,
    IconData? icon,
    bool filled = false,
  }) {
    return SizedBox(
      height: 32,
      child: filled
          ? ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                context.tx(label),
                style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withValues(alpha: 0.55)),
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: icon != null ? Icon(icon, size: 14) : const SizedBox.shrink(),
              label: Text(
                context.tx(label),
                style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
    );
  }

  Widget _compactIconBtn({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        icon: Icon(icon, size: 18, color: color),
        onPressed: onPressed,
      ),
    );
  }

  Future<void> _respondExtraQuote(String bookingId, bool approved) async {
    if (bookingId.isEmpty) return;
    try {
      await _jobService.respondToExtraQuote(bookingId: bookingId, approved: approved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(approved ? 'Extra parts quote approved.' : 'Extra parts quote rejected.'),
            backgroundColor: approved ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  void _showWarrantyReworkDialog(Map<String, dynamic> booking) {
    final noteCtrl = TextEditingController();
    AppDialogs.showAnimated(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Claim 7-Day Warranty Rework', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Describe the recurring issue for free rework...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final text = noteCtrl.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(ctx);
              try {
                await _jobService.claimWarrantyRework(booking: booking, issueNote: text);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Warranty rework request submitted!'), backgroundColor: Colors.green),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text('Submit Claim'),
          ),
        ],
      ),
    );
  }

  void _showComplaintDialog(Map<String, dynamic> booking) {
    AppDialogs.showAnimated(
      context: context,
      builder: (_) => BookingComplaintDialog(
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.gavel_rounded, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Disputes & Resolution Center', style: AppTheme.headingStyle(size: 17)),
                      Text('Fair mediation & refund tracking', style: AppTheme.bodyStyle(size: 12, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.verified_user_outlined, size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text('No active disputes', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                            const SizedBox(height: 4),
                            Text('All your bookings are running smoothly.', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      controller: scrollCtrl,
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final c = items[i];
                        final st = c.status.toLowerCase();
                        final bool isResolved = st == 'resolved';
                        final bool isRefunded = st.contains('refund');
                        final bool isInReview = st.contains('review') || st.contains('investigat');

                        Color badgeBg;
                        Color badgeColor;
                        String statusLabel;

                        if (isRefunded) {
                          badgeBg = const Color(0xFF8B5CF6).withValues(alpha: 0.15);
                          badgeColor = const Color(0xFF7C3AED);
                          statusLabel = 'Refunded';
                        } else if (isResolved) {
                          badgeBg = Colors.green.withValues(alpha: 0.15);
                          badgeColor = Colors.green.shade800;
                          statusLabel = 'Resolved';
                        } else if (isInReview) {
                          badgeBg = Colors.blue.withValues(alpha: 0.15);
                          badgeColor = Colors.blue.shade800;
                          statusLabel = 'In Review';
                        } else {
                          badgeBg = Colors.orange.withValues(alpha: 0.15);
                          badgeColor = Colors.orange.shade900;
                          statusLabel = 'Open Dispute';
                        }

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: AppTheme.borderColor(context)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.subject,
                                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        statusLabel,
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeColor),
                                      ),
                                    ),
                                  ],
                                ),
                                if (c.serviceTitle != null && c.serviceTitle!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.build_circle_outlined, size: 13, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          c.serviceTitle!,
                                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  c.reason,
                                  style: TextStyle(fontSize: 12.5, color: AppTheme.textColor(context)),
                                ),
                                if (c.adminResponse != null && c.adminResponse!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.successSurfaceColor(context),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppTheme.successBorderColor(context)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.admin_panel_settings, size: 14, color: AppTheme.successTextColor(context)),
                                            const SizedBox(width: 5),
                                            Text(
                                              'Official Admin Resolution:',
                                              style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.successTextColor(context)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          c.adminResponse!,
                                          style: TextStyle(fontSize: 12, color: AppTheme.successTextColor(context)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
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

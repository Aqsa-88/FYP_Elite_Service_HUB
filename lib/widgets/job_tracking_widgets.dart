import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';
import '../services/job_lifecycle_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../utils/validators.dart';
import 'app_dialogs.dart';

/// Compact 5-step horizontal progress indicator for live job stages (GAP 1).
class JobStageTimeline extends StatelessWidget {
  final Map<String, dynamic> booking;

  const JobStageTimeline({super.key, required this.booking});

  static const List<String> _labels = [
    'Booked',
    'Confirmed',
    'En Route',
    'Working',
    'Done',
  ];

  @override
  Widget build(BuildContext context) {
    final stage = JobLifecycleService.resolveJobStage(booking);
    if (stage == 'Cancelled') return const SizedBox.shrink();

    final currentIdx = JobLifecycleService.stageIndex(stage);
    final accent = AppTheme.accentColor(context);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.canvasColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tx('Live Progress'),
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.mutedTextColor(context),
                ),
              ),
              Text(
                context.tx(stage),
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(_labels.length, (i) {
              final reached = i <= currentIdx;
              final isCurrent = i == currentIdx;
              return Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (i > 0)
                          Expanded(
                            child: Container(
                              height: 2.5,
                              color: i <= currentIdx
                                  ? accent
                                  : AppTheme.borderColor(context),
                            ),
                          ),
                        Container(
                          width: isCurrent ? 14 : 10,
                          height: isCurrent ? 14 : 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: reached ? accent : AppTheme.borderColor(context),
                            border: isCurrent
                                ? Border.all(
                                    color: accent.withValues(alpha: 0.35),
                                    width: 3,
                                  )
                                : null,
                          ),
                        ),
                        if (i < _labels.length - 1)
                          Expanded(
                            child: Container(
                              height: 2.5,
                              color: i < currentIdx
                                  ? accent
                                  : AppTheme.borderColor(context),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tx(_labels[i]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                        color: reached
                            ? AppTheme.textColor(context)
                            : AppTheme.mutedTextColor(context),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Shows the Customer's 4-digit Arrival/Start OTP PIN before work begins (GAP 2).
class CustomerOtpBadge extends StatelessWidget {
  final Map<String, dynamic> booking;

  const CustomerOtpBadge({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final otp = (booking['startOtp'] ?? '').toString().trim();
    final verified = booking['otpVerified'] == true;
    final stage = JobLifecycleService.resolveJobStage(booking);

    if (otp.length != 4 ||
        verified ||
        stage == 'Completed' ||
        stage == 'Cancelled' ||
        stage == 'In Progress') {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.mintSurfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.accentColor(context).withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.pin_outlined, size: 18, color: AppTheme.accentColor(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tx('Share Arrival OTP to Start Work:'),
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textColor(context),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              otp,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows Provider's itemized extra-parts quote with Approve/Reject gate (GAP 3).
class ExtraQuoteBanner extends StatefulWidget {
  final Map<String, dynamic> booking;
  final FutureOr<void> Function(bool approved)? onRespond;

  const ExtraQuoteBanner({
    super.key,
    required this.booking,
    this.onRespond,
  });

  @override
  State<ExtraQuoteBanner> createState() => _ExtraQuoteBannerState();
}

class _ExtraQuoteBannerState extends State<ExtraQuoteBanner> {
  bool _submitting = false;

  Future<void> _handleRespond(bool approved) async {
    if (_submitting || widget.onRespond == null) return;
    setState(() => _submitting = true);
    try {
      await widget.onRespond!(approved);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final note = (booking['extraQuoteNote'] ?? '').toString().trim();
    final amount = booking['extraQuoteAmount'];
    final status = (booking['extraQuoteStatus'] ?? '').toString().trim();

    if (note.isEmpty || amount == null || status.isEmpty) {
      return const SizedBox.shrink();
    }

    final isPending = status == 'Pending';
    final isApproved = status == 'Approved';

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: isApproved
            ? AppTheme.successSurfaceColor(context)
            : AppTheme.warningSurfaceColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isApproved
              ? AppTheme.successBorderColor(context)
              : Colors.amber.shade400,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Extra Parts / Work Quote ($status)',
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isApproved
                        ? AppTheme.successTextColor(context)
                        : AppTheme.warningTextColor(context),
                  ),
                ),
              ),
              Text(
                'PKR $amount',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            note,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppTheme.textColor(context),
            ),
          ),
          if (isPending && widget.onRespond != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _submitting ? null : () => _handleRespond(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: Text(context.tx('Reject'), style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _submitting ? null : () => _handleRespond(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text(
                    _submitting ? '...' : context.tx('Approve Quote'),
                    style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Shows 7-day warranty status and 1-tap free rework claim on Completed jobs (GAP 4).
class WarrantyBadgeCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback? onClaimRework;

  const WarrantyBadgeCard({
    super.key,
    required this.booking,
    this.onClaimRework,
  });

  @override
  Widget build(BuildContext context) {
    final daysLeft = JobLifecycleService.warrantyDaysRemaining(booking);
    if (daysLeft <= 0) return const SizedBox.shrink();

    final claimed = booking['reworkClaimed'] == true;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.successSurfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.successBorderColor(context)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, size: 18, color: AppTheme.successTextColor(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              claimed
                  ? 'Warranty Rework Claimed (Under Review)'
                  : '7-Day Warranty Active • $daysLeft day${daysLeft == 1 ? '' : 's'} left',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.successTextColor(context),
              ),
            ),
          ),
          if (!claimed && onClaimRework != null)
            TextButton(
              onPressed: onClaimRework,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                context.tx('Claim Rework'),
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.successTextColor(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Schedule-aware booking reschedule modal enforcing provider availableDays & working hours.
class RescheduleBookingDialog {
  static Future<void> show({
    required BuildContext context,
    required Map<String, dynamic> booking,
    required FirestoreService firestoreService,
  }) async {
    if (!AppValidators.canRescheduleBooking(
      booking['bookingStatus']?.toString(),
      booking['jobStage']?.toString(),
    )) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tx('Cannot reschedule once work has started or booking closed.')),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    String? availableDays;
    String? timeRange;
    final svcId = booking['serviceId']?.toString() ?? '';
    if (svcId.isNotEmpty) {
      try {
        final rules = await firestoreService.getServiceScheduleRules(svcId);
        availableDays = rules.availableDays;
        timeRange = rules.timeRange;
      } catch (_) {}
    }
    if (!context.mounted) return;

    DateTime? pickedDate;
    String? pickedSlot;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var firstAvailable = today;
    for (var i = 0; i < 14; i++) {
      final candidate = today.add(Duration(days: i));
      if (AppValidators.isWithinAvailableDays(availableDays, candidate)) {
        firstAvailable = candidate;
        break;
      }
    }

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
                Expanded(
                  child: Text(
                    context.tx('Reschedule Booking'),
                    style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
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
                    'Select a new date and time for "${booking['title'] ?? 'Service'}":',
                    style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.mutedTextColor(context)),
                  ),
                  if ((availableDays ?? '').isNotEmpty || (timeRange ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${availableDays ?? 'All Days'}${(timeRange ?? '').isNotEmpty ? ' • $timeRange' : ''}',
                        style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: pickedDate ?? firstAvailable,
                        firstDate: today,
                        lastDate: today.add(const Duration(days: 90)),
                        selectableDayPredicate: (d) => AppValidators.isWithinAvailableDays(availableDays, d),
                      );
                      if (picked != null) {
                        setDialogState(() {
                          pickedDate = picked;
                          pickedSlot = null;
                        });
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
                            pickedDate == null ? context.tx('Choose Date') : DateFormat('dd MMM yyyy').format(pickedDate!),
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
                  Text(context.tx('Select Slot:'), style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: AppValidators.standardHourlySlots.map((slot) {
                      final selected = pickedSlot == slot;
                      bool allowed = true;
                      if (pickedDate != null) {
                        final dt = AppValidators.parseSlotDateTime(pickedDate!, slot);
                        allowed = dt != null &&
                            AppValidators.isFutureSlot(dt) &&
                            AppValidators.isWithinWorkingHours(timeRange, dt);
                      }
                      return ChoiceChip(
                        label: Text(
                          slot,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: selected
                                ? Colors.white
                                : (allowed ? AppTheme.textColor(context) : Colors.grey.shade400),
                          ),
                        ),
                        selected: selected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppTheme.chipBgColor(context),
                        onSelected: !allowed
                            ? null
                            : (val) {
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
                child: Text(context.tx('Cancel'), style: GoogleFonts.poppins(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: (pickedDate == null || pickedSlot == null)
                    ? null
                    : () async {
                        final slotDateTime = AppValidators.parseSlotDateTime(pickedDate!, pickedSlot!);
                        if (slotDateTime == null ||
                            !AppValidators.isFutureSlot(slotDateTime) ||
                            !AppValidators.isWithinAvailableDays(availableDays, pickedDate!) ||
                            !AppValidators.isWithinWorkingHours(timeRange, slotDateTime)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Selected date or time is outside provider working schedule.'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          return;
                        }
                        final newDateStr = DateFormat('dd MMM yyyy').format(pickedDate!);
                        try {
                          await firestoreService.rescheduleBooking(
                            bookingId: booking['id']?.toString() ?? '',
                            newDate: newDateStr,
                            newTimeSlot: pickedSlot!,
                            serviceTitle: booking['title']?.toString() ?? 'Service',
                            providerId: booking['providerId']?.toString(),
                          );
                          if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Booking rescheduled to $newDateStr at $pickedSlot.'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to reschedule: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                child: Text(context.tx('Confirm Reschedule'), style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
              ),
            ],
          );
        },
      ),
    );
  }
}

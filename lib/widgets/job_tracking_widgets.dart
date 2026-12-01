import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/job_lifecycle_service.dart';
import '../theme/app_theme.dart';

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
                'Live Progress',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.mutedTextColor(context),
                ),
              ),
              Text(
                stage,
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
                      _labels[i],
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
              'Share Arrival OTP to Start Work:',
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
class ExtraQuoteBanner extends StatelessWidget {
  final Map<String, dynamic> booking;
  final void Function(bool approved)? onRespond;

  const ExtraQuoteBanner({
    super.key,
    required this.booking,
    this.onRespond,
  });

  @override
  Widget build(BuildContext context) {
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
          if (isPending && onRespond != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => onRespond!(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: Text('Reject', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => onRespond!(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text('Approve Quote', style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w600)),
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
                'Claim Rework',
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

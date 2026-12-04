import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/job_lifecycle_service.dart';
import '../theme/app_theme.dart';

/// Provider-side action bar for advancing live stages, verifying OTP, and quoting extra parts.
class ProviderJobActionBar extends StatelessWidget {
  final Map<String, dynamic> booking;
  final bool isBusy;
  final VoidCallback onDecline;
  final VoidCallback onAccept;
  final VoidCallback onMarkOnTheWay;
  final VoidCallback onVerifyOtpStart;
  final VoidCallback onSendExtraQuote;
  final VoidCallback onMarkCompleted;

  const ProviderJobActionBar({
    super.key,
    required this.booking,
    required this.isBusy,
    required this.onDecline,
    required this.onAccept,
    required this.onMarkOnTheWay,
    required this.onVerifyOtpStart,
    required this.onSendExtraQuote,
    required this.onMarkCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final status = (booking['bookingStatus'] ?? 'Pending').toString().trim().toLowerCase();
    final stage = JobLifecycleService.resolveJobStage(booking);

    if (status == 'pending') {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          OutlinedButton(
            onPressed: isBusy ? null : onDecline,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            child: const Text('Decline'),
          ),
          ElevatedButton(
            onPressed: isBusy ? null : onAccept,
            child: const Text('Accept'),
          ),
        ],
      );
    }

    if (status == 'confirmed' || status == 'active') {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          if (stage == 'Confirmed')
            OutlinedButton.icon(
              onPressed: isBusy ? null : onMarkOnTheWay,
              icon: const Icon(Icons.directions_car_outlined, size: 16),
              label: const Text('On The Way'),
            ),
          if (stage == 'Confirmed' || stage == 'On The Way')
            ElevatedButton.icon(
              onPressed: isBusy ? null : onVerifyOtpStart,
              icon: const Icon(Icons.pin_outlined, size: 16),
              label: const Text('Verify OTP & Start'),
            ),
          if (stage == 'In Progress') ...[
            OutlinedButton.icon(
              onPressed: isBusy ? null : onSendExtraQuote,
              icon: const Icon(Icons.receipt_long_outlined, size: 16),
              label: const Text('Extra Parts Quote'),
            ),
            ElevatedButton.icon(
              onPressed: isBusy ? null : onMarkCompleted,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
              icon: const Icon(Icons.check_circle_outline, size: 16, color: Colors.white),
              label: const Text('Mark Completed', style: TextStyle(color: Colors.white)),
            ),
          ],
        ],
      );
    }

    return const SizedBox.shrink();
  }
}

/// Dialogs used by Provider to enter Customer Arrival OTP or send Extra-Parts Quote.
class ProviderJobDialogs {
  static Future<String?> showOtpVerifyDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Enter Customer Arrival OTP', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ask the customer for the 4-digit OTP shown on their Active Bookings card.',
              style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.mutedTextColor(ctx)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 6),
              decoration: const InputDecoration(hintText: '••••', counterText: ''),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Start Job'),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => ctrl.dispose());
    return res;
  }

  static Future<({String note, double amount})?> showExtraQuoteDialog(BuildContext context) async {
    final noteCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final res = await showDialog<({String note, double amount})>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Extra Parts / Work Quote', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Send an itemized upfront quote. Work charges stay locked unless the customer approves.',
              style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.mutedTextColor(ctx)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Item / Part Description'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (PKR)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              final note = noteCtrl.text.trim();
              if (note.isEmpty || amt <= 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Enter valid item and PKR amount.')),
                );
                return;
              }
              Navigator.pop(ctx, (note: note, amount: amt));
            },
            child: const Text('Send Quote'),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      noteCtrl.dispose();
      amountCtrl.dispose();
    });
    return res;
  }
}

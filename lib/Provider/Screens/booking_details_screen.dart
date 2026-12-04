import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';
import '../../services/job_lifecycle_service.dart';
import '../../utils/app_strings.dart';
import '../../utils/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/job_tracking_widgets.dart';
import '../../widgets/provider_job_actions.dart';
import '../../widgets/booking_invoice_sheet.dart';
import 'package:intl/intl.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({Key? key}) : super(key: key);

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final JobLifecycleService _jobService = JobLifecycleService();
  final Set<String> _updatingBookingIds = <String>{};
  final Map<String, Future<DocumentSnapshot>> _profileFutureCache = {};

  Future<void> _runAction(
    String bookingId,
    Future<void> Function() task,
    String successMessage,
    Color snackColor,
  ) async {
    if (_updatingBookingIds.contains(bookingId)) return;
    setState(() => _updatingBookingIds.add(bookingId));
    try {
      await task();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage), backgroundColor: snackColor),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'.replaceAll('Exception: ', '')), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingBookingIds.remove(bookingId));
    }
  }

  // --- Theme Colors ---
  final Color primaryColor = const Color(0xFF00675B); // Teal
  final Color cancelledColor = const Color(0xFFE53935); // Red
  final Color confirmedColor = const Color(0xFF43A047); // Green
  final Color pendingColor = const Color(0xFFFB8C00); // Orange
  final Color activeColor = const Color(0xFF2196F3); // Blue for Active/In Progress

  // --- Helper to get color based on Booking Status ---
  Color _getBookingStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'cancelled':
        return cancelledColor;
      case 'confirmed':
      case 'completed':
        return confirmedColor;
      case 'pending':
        return pendingColor;
      case 'active':
      case 'in_progress':
        return activeColor;
      default:
        return Colors.grey;
    }
  }

  // --- Widget for Status Badges ---
  Widget _buildStatusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  // --- Widget for a single booking card ---
  Widget _buildBookingCard(Map<String, dynamic> booking) {
    final status = booking['bookingStatus'] ?? 'Pending';
    final statusColor = _getBookingStatusColor(status);
    final Timestamp? timestamp = booking['timestamp'];
    final String dateStr = timestamp != null 
        ? DateFormat('dd MMM yyyy, hh:mm a').format(timestamp.toDate()) 
        : 'N/A';

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    context.tx("Booking Summary"),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20, thickness: 1),

            // Customer Name Fetcher
            Builder(
              builder: (context) {
                final customerUid = booking['userId']?.toString() ?? '';
                if (customerUid.isEmpty) {
                  return _buildDetailRow(
                    "Customer Name",
                    const Text("Unknown Customer", style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
                  );
                }
                return FutureBuilder<DocumentSnapshot>(
                  future: _profileFutureCache.putIfAbsent(
                    customerUid,
                    () => FirebaseFirestore.instance
                        .collection('public_profiles')
                        .doc(customerUid)
                        .get(),
                  ),
                  builder: (context, snapshot) {
                    String customerName = "Loading...";
                    String? customerImage;
                    if (snapshot.hasData && snapshot.data!.exists) {
                      final data = snapshot.data!.data() as Map<String, dynamic>?;
                      customerName = data?['name']?.toString() ?? "Unknown Customer";
                      customerImage = data?['profileImage']?.toString();
                    } else if (snapshot.connectionState == ConnectionState.done) {
                      customerName = "Unknown Customer";
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDetailRow(
                          "Customer Name",
                          Text(
                            customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              Navigator.pushNamed(context, '/ChatScreen', arguments: {
                                'receiverId': customerUid,
                                'receiverName': customerName,
                                'receiverImage': customerImage,
                                'serviceId': booking['serviceId']?.toString(),
                                'serviceTitle': booking['title']?.toString(),
                              });
                            },
                            icon: Icon(Icons.chat_bubble_outline, size: 15, color: primaryColor),
                            label: Text(context.tx("Chat with Customer"), style: TextStyle(color: primaryColor, fontSize: 12.5)),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            _buildDetailRow(
              context.tx("Service"),
              Text(
                booking['title']?.toString() ?? 'N/A',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5),
              ),
            ),
            _buildDetailRow(
              context.tx("Price"),
              Text(
                AppValidators.formatPkr((booking['price'] ?? '').toString()),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
            _buildDetailRow(
              context.tx("Booking Status"),
              _buildStatusBadge(context.tx(status), statusColor),
            ),
            _buildDetailRow(
              context.tx("Payment Status"),
              () {
                final payLower = (booking['paymentStatus'] ?? '').toString().trim().toLowerCase();
                final isCashPending = payLower.contains('cash');
                final isRefunded = payLower == 'refunded' || status.toLowerCase() == 'refunded';
                final isRefundRequested = payLower.contains('refund');
                final isPaid = payLower == 'paid' ||
                    (!isCashPending && !isRefundRequested && (status.toLowerCase() == 'active' || status.toLowerCase() == 'completed'));
                final payLabel = isRefunded
                    ? 'Refunded'
                    : (isRefundRequested
                        ? 'Refund Requested'
                        : (isPaid
                            ? context.tx("Paid")
                            : (isCashPending
                                ? "Cash Due"
                                : (status.toLowerCase() == 'cancelled' ? "Void" : context.tx("Unpaid")))));
                final payColor = isPaid
                    ? confirmedColor
                    : (isRefundRequested || status.toLowerCase() == 'cancelled' ? cancelledColor : pendingColor);
                return _buildStatusBadge(payLabel, payColor);
              }(),
            ),
            _buildDetailRow(
              context.tx("Date"),
              Text(dateStr, style: const TextStyle(fontSize: 13)),
            ),
            if (booking['scheduledDate'] != null)
              _buildDetailRow(
                context.tx("Scheduled"),
                Text(
                  "${booking['scheduledDate']} ${booking['scheduledTime'] ?? ''}",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: primaryColor),
                ),
              ),
            JobStageTimeline(booking: booking),
            ExtraQuoteBanner(booking: booking),
            WarrantyBadgeCard(booking: booking),
            const SizedBox(height: 8),
            if (status.toLowerCase() != 'pending')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => BookingInvoiceSheet.showFromBooking(context, booking),
                  icon: Icon(Icons.receipt_long_outlined, size: 15, color: primaryColor),
                  label: Text(context.tx('Digital Invoice'), style: TextStyle(color: primaryColor, fontSize: 12.5)),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: ProviderJobActionBar(
                booking: booking,
                isBusy: _updatingBookingIds.contains(booking['id']),
                onDecline: () => _runAction(
                  booking['id'].toString(),
                  () => _firestoreService.updateBookingStatus(booking['id'].toString(), 'Cancelled'),
                  'Booking declined.',
                  Colors.red,
                ),
                onAccept: () => _runAction(
                  booking['id'].toString(),
                  () => _jobService.advanceStage(
                    bookingId: booking['id'].toString(),
                    newStage: 'Confirmed',
                    newBookingStatus: 'Confirmed',
                  ),
                  'Booking accepted & Arrival OTP generated!',
                  Colors.green,
                ),
                onMarkOnTheWay: () => _runAction(
                  booking['id'].toString(),
                  () => _jobService.advanceStage(
                    bookingId: booking['id'].toString(),
                    newStage: 'On The Way',
                  ),
                  'Customer notified: You are On The Way!',
                  primaryColor,
                ),
                onVerifyOtpStart: () async {
                  final otp = await ProviderJobDialogs.showOtpVerifyDialog(context);
                  if (otp == null || otp.isEmpty) return;
                  await _runAction(
                    booking['id'].toString(),
                    () => _jobService.verifyOtpAndStartJob(
                      bookingId: booking['id'].toString(),
                      enteredOtp: otp,
                    ),
                    'OTP Verified! Work started.',
                    Colors.green,
                  );
                },
                onSendExtraQuote: () async {
                  final quote = await ProviderJobDialogs.showExtraQuoteDialog(context);
                  if (quote == null) return;
                  await _runAction(
                    booking['id'].toString(),
                    () => _jobService.sendExtraPartsQuote(
                      bookingId: booking['id'].toString(),
                      note: quote.note,
                      amount: quote.amount,
                    ),
                    'Extra parts quote sent to customer for approval.',
                    primaryColor,
                  );
                },
                onMarkCompleted: () => _runAction(
                  booking['id'].toString(),
                  () => _jobService.completeJobWithWarranty(booking['id'].toString()),
                  'Completed! 7-Day Warranty activated.',
                  Colors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper function for consistent detail rows
  Widget _buildDetailRow(String label, Widget valueWidget) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Builder(
              builder: (context) => Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13.5,
                  color: AppTheme.mutedTextColor(context),
                ),
              ),
            ),
          ),
          const Text(
            ": ",
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          Expanded(
            child: valueWidget,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvasColor(context),
      appBar: AppTheme.buildAppBar(context, title: context.tx("Booking Details")),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _firestoreService.getProviderBookings(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    "Unable to load bookings: ${snapshot.error}",
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text("No bookings yet", style: TextStyle(fontSize: 18, color: Colors.grey[500])),
                    ],
                  ),
                );
              }

              final bookings = snapshot.data!;

              return ListView.builder(
                padding: const EdgeInsets.only(top: 10, bottom: 20),
                itemCount: bookings.length,
                itemBuilder: (context, index) {
                  return _buildBookingCard(bookings[index]);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
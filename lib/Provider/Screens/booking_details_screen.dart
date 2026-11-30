import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import 'package:intl/intl.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({Key? key}) : super(key: key);

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final Set<String> _updatingBookingIds = <String>{};

  Future<void> _updateStatus(String bookingId, String newStatus, String successMessage, Color snackColor) async {
    if (_updatingBookingIds.contains(bookingId)) return;
    setState(() => _updatingBookingIds.add(bookingId));
    try {
      await _firestoreService.updateBookingStatus(bookingId, newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage), backgroundColor: snackColor),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update booking: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _updatingBookingIds.remove(bookingId));
      }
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
                const Expanded(
                  child: Text(
                    "Booking Summary",
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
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
                  future: FirebaseFirestore.instance.collection('users').doc(customerUid).get(),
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
                            label: Text("Chat with Customer", style: TextStyle(color: primaryColor, fontSize: 12.5)),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            _buildDetailRow(
              "Service",
              Text(
                booking['title']?.toString() ?? 'N/A',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5),
              ),
            ),
            _buildDetailRow(
              "Price",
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
              "Booking Status",
              _buildStatusBadge(status, statusColor),
            ),
            _buildDetailRow(
              "Payment Status",
              _buildStatusBadge(
                status.toLowerCase() == 'confirmed' ||
                        status.toLowerCase() == 'active' ||
                        status.toLowerCase() == 'completed'
                    ? "Paid"
                    : (status.toLowerCase() == 'cancelled' ? "Void" : "Pending"),
                status.toLowerCase() == 'confirmed' ||
                        status.toLowerCase() == 'active' ||
                        status.toLowerCase() == 'completed'
                    ? confirmedColor
                    : (status.toLowerCase() == 'cancelled' ? cancelledColor : pendingColor),
              ),
            ),
            _buildDetailRow(
              "Date",
              Text(dateStr, style: const TextStyle(fontSize: 13)),
            ),
            if (booking['scheduledDate'] != null)
              _buildDetailRow(
                "Scheduled",
                Text(
                  "${booking['scheduledDate']} ${booking['scheduledTime'] ?? ''}",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: primaryColor),
                ),
              ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  if (status.toLowerCase() == 'pending') ...[
                    OutlinedButton(
                      onPressed: _updatingBookingIds.contains(booking['id'])
                          ? null
                          : () => _updateStatus(
                                booking['id'].toString(),
                                'Cancelled',
                                'Booking declined.',
                                Colors.red,
                              ),
                      style: OutlinedButton.styleFrom(foregroundColor: cancelledColor),
                      child: const Text("Decline"),
                    ),
                    ElevatedButton(
                      onPressed: _updatingBookingIds.contains(booking['id'])
                          ? null
                          : () => _updateStatus(
                                booking['id'].toString(),
                                'Confirmed',
                                'Booking accepted!',
                                Colors.green,
                              ),
                      style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                      child: const Text("Accept", style: TextStyle(color: Colors.white)),
                    ),
                  ] else if (status.toLowerCase() == 'active' || status.toLowerCase() == 'confirmed') ...[
                    ElevatedButton.icon(
                      onPressed: _updatingBookingIds.contains(booking['id'])
                          ? null
                          : () => _updateStatus(
                                booking['id'].toString(),
                                'Completed',
                                'Booking marked Completed!',
                                Colors.green,
                              ),
                      icon: const Icon(Icons.check_circle_outline, size: 16, color: Colors.white),
                      label: const Text("Mark Completed", style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(backgroundColor: confirmedColor),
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

  // Helper function for consistent detail rows
  Widget _buildDetailRow(String label, Widget valueWidget) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13.5,
                color: Colors.black54,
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
      backgroundColor: Colors.grey.shade50,
       appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Booking Details", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: Color(0xFF1E293B))),
      ),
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
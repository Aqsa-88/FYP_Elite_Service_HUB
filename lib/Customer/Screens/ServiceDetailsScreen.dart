import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../../models/service_model.dart';
import '../../models/feedback.dart';
import '../../services/firestore_service.dart';
import '../../widgets/animated_button.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final ServiceModel service;

  const ServiceDetailsScreen({
    super.key,
    required this.service,
  });

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String _providerName = 'Loading...';
  String? _providerImage;
  String? _providerPhone;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _fetchProviderInfo();
  }

  void _fetchProviderInfo() async {
    try {
      final userData = await _firestoreService.getUserData(widget.service.providerId);
      if (mounted && userData != null) {
        setState(() {
          _providerName = userData['name'] ?? 'Provider';
          _providerImage = userData['profileImage']?.toString();
          _providerPhone = userData['phone']?.toString();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _providerName = 'Provider');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderSection(),
                  const SizedBox(height: 20),
                  _buildScheduleSection(),
                  const SizedBox(height: 20),
                  _buildDescriptionSection(),
                  const SizedBox(height: 20),
                  _buildContactSection(context),
                  const SizedBox(height: 24),
                  _buildReviewsSection(),
                  const SizedBox(height: 100), // Space for bottom button
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomAction(context),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: const Color(0xFF00675B),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        StreamBuilder<List<String>>(
          stream: _firestoreService.getFavoritesStream(),
          builder: (context, favSnap) {
            final isSaved = (favSnap.data ?? []).contains(widget.service.id);
            return IconButton(
              icon: Icon(
                isSaved ? Icons.bookmark : Icons.bookmark_border,
                color: Colors.white,
              ),
              onPressed: () => _firestoreService.toggleFavorite(widget.service.id),
            );
          },
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            _buildServiceImage(widget.service), // Use helper method
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.transparent,
                    Colors.black.withOpacity(0.5),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method for Image Display (Base64 + URL support)
  Widget _buildServiceImage(ServiceModel service) {
    if (service.imageBase64 != null && service.imageBase64!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(service.imageBase64!),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        );
      } catch (e) {
        debugPrint("Image Decode Error: $e");
      }
    }
    
    if (service.imageUrl != null && service.imageUrl!.isNotEmpty) {
      return service.imageUrl!.startsWith('http')
          ? Image.network(
              service.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
            )
          : Image.asset(
              service.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
            );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[300],
      child: const Icon(Icons.image, size: 100, color: Colors.grey),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                widget.service.title,
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFCAEEEF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.star, color: Colors.orange, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    widget.service.rating.toString(),
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF00675B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.location_on, color: Color(0xFF00675B), size: 18),
            const SizedBox(width: 4),
            Text(
              widget.service.location,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          widget.service.price,
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF00675B),
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Description',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.service.description,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey[700],
                height: 1.6,
              ),
            ),
            if (widget.service.timeRange != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.access_time_filled, color: Color(0xFF00675B), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Available: ${widget.service.timeRange}',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContactSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Provider Info',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: const Color(0xFFCAEEEF),
                  backgroundImage: (_providerImage != null && _providerImage!.isNotEmpty)
                      ? MemoryImage(base64Decode(_providerImage!))
                      : null,
                  child: (_providerImage == null || _providerImage!.isEmpty)
                      ? const Icon(Icons.person, color: Color(0xFF00675B))
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _providerName,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        "Provider ID: ${widget.service.providerId.length > 5 ? '${widget.service.providerId.substring(0, 5)}...' : widget.service.providerId}",
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF00675B)),
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      '/ChatScreen',
                      arguments: {
                        'receiverId': widget.service.providerId,
                        'receiverName': _providerName,
                        'receiverImage': _providerImage,
                        'serviceId': widget.service.id,
                        'serviceTitle': widget.service.title,
                      },
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.call_outlined, color: Color(0xFF00675B)),
                  onPressed: () {
                    final phoneText = (_providerPhone != null && _providerPhone!.isNotEmpty)
                        ? 'Provider Phone: $_providerPhone'
                        : 'Phone number not listed. Please use Chat.';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(phoneText)),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

  bool _isBooking = false;

  Future<void> _pickScheduleDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickScheduleTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  Widget _buildScheduleSection() {
    final dateText = _selectedDate != null
        ? DateFormat('dd MMM yyyy').format(_selectedDate!)
        : 'Select Date';
    final timeText = _selectedTime != null
        ? _selectedTime!.format(context)
        : 'Select Time';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preferred Schedule',
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickScheduleDate,
                    icon: const Icon(Icons.calendar_today, size: 16, color: Color(0xFF00675B)),
                    label: Text(dateText, style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black87)),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickScheduleTime,
                    icon: const Icon(Icons.access_time, size: 16, color: Color(0xFF00675B)),
                    label: Text(timeText, style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black87)),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Customer Reviews',
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<FeedbackModel>>(
          stream: _firestoreService.getServiceFeedbacks(widget.service.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final reviews = snapshot.data ?? [];
            if (reviews.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'No reviews yet for this service.',
                  style: GoogleFonts.poppins(color: Colors.grey, fontSize: 13),
                ),
              );
            }
            return Column(
              children: reviews.map((r) {
                final dateStr = r.createdAt != null
                    ? DateFormat('dd MMM yyyy').format(r.createdAt!)
                    : '';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ...List.generate(
                              5,
                              (i) => Icon(
                                i < r.rating.round() ? Icons.star : Icons.star_border,
                                size: 16,
                                color: Colors.amber,
                              ),
                            ),
                            const Spacer(),
                            Text(dateStr, style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                        if (r.comment.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(r.comment, style: GoogleFonts.poppins(fontSize: 13)),
                        ],
                        if (r.providerReply != null && r.providerReply!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Provider Reply: ${r.providerReply}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFF00675B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  void _handleBookNow() async {
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select your preferred date and time slot first."),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isBooking = true);
    try {
      final alreadyBooked = await _firestoreService.hasActiveBooking(widget.service.id);
      if (alreadyBooked) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("You already have a pending or active booking for this service."),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final scheduledDate = DateFormat('dd MMM yyyy').format(_selectedDate!);
      final scheduledTime = _selectedTime!.format(context);

      final slotTaken = await _firestoreService.isTimeSlotTaken(
        widget.service.id,
        scheduledDate,
        scheduledTime,
      );
      if (slotTaken) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("This date & time slot is already booked. Please choose another slot."),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      await _firestoreService.createBooking(
        providerId: widget.service.providerId,
        serviceId: widget.service.id,
        title: widget.service.title,
        price: widget.service.price,
        location: widget.service.location,
        description: widget.service.description,
        serviceImage: widget.service.imageBase64 ?? widget.service.imageUrl,
        scheduledDate: scheduledDate,
        scheduledTime: scheduledTime,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Booking Request Created! Please proceed to payment."), backgroundColor: Color(0xFF00675B)),
        );
        Navigator.pushReplacementNamed(context, '/ActiveBooking');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  Widget _buildBottomAction(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -5),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: AnimatedButton(
                onPressed: _isBooking ? () {} : _handleBookNow,
                text: _isBooking ? 'Processing...' : 'Book Now',
                color: const Color(0xFF00675B),
                height: 56,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

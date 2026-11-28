import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert'; // Import this
import '../../models/service_model.dart';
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
                  const SizedBox(height: 24),
                  _buildDescriptionSection(),
                  const SizedBox(height: 24),
                  _buildContactSection(context),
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

  void _handleBookNow() async {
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

      await _firestoreService.createBooking(
        providerId: widget.service.providerId,
        serviceId: widget.service.id,
        title: widget.service.title,
        price: widget.service.price,
        location: widget.service.location,
        description: widget.service.description,
        serviceImage: widget.service.imageBase64 ?? widget.service.imageUrl,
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

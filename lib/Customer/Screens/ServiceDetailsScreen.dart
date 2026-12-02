import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/service_model.dart';
import '../../models/feedback.dart';
import '../../services/booking_batch_service.dart';
import '../../services/cart_service.dart';
import '../../services/firestore_service.dart';
import '../../services/provider_trust_service.dart';
import '../../utils/app_strings.dart';
import '../../utils/image_utils.dart';
import '../../utils/validators.dart';
import '../../widgets/animated_button.dart';
import '../../widgets/provider_trust_widgets.dart';
import '../../theme/app_theme.dart';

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
  final ProviderTrustService _trustService = ProviderTrustService();
  String _providerName = 'Loading...';
  String? _providerImage;
  String? _providerPhone;
  ProviderTrustSummary _trustSummary = const ProviderTrustSummary();
  DateTime? _selectedDate;
  String? _selectedSlot;

  @override
  void initState() {
    super.initState();
    _fetchProviderInfo();
  }

  void _fetchProviderInfo() async {
    try {
      final userData = await _firestoreService.getUserData(widget.service.providerId);
      final trust = await _trustService.fetchSummary(widget.service.providerId);
      if (mounted) {
        setState(() {
          _providerName = userData?['name'] ?? 'Provider';
          _providerImage = userData?['profileImage']?.toString();
          _providerPhone = userData?['phone']?.toString();
          _trustSummary = trust;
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
      backgroundColor: AppTheme.scaffoldColor(context),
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

  // Helper method for Image Display (safe Base64 + URL support)
  Widget _buildServiceImage(ServiceModel service) {
    final source = (service.imageBase64 != null && service.imageBase64!.isNotEmpty)
        ? service.imageBase64
        : service.imageUrl;
    return ImageUtils.buildImage(
      source,
      fallback: Container(
        color: Colors.grey[300],
        child: const Icon(Icons.image, size: 100, color: Colors.grey),
      ),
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textColor(context),
                ),
              ),
            ),
            const SizedBox(width: 8),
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
                    widget.service.rating <= 0 ? 'New' : widget.service.rating.toStringAsFixed(1),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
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
            const Icon(Icons.location_on, color: Color(0xFF00675B), size: 17),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                widget.service.location,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          AppValidators.formatPkr(widget.service.price),
          style: GoogleFonts.poppins(
            fontSize: 17,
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
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.service.description,
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                color: AppTheme.mutedTextColor(context),
                height: 1.55,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.successSurfaceColor(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.successBorderColor(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF16A34A),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'دستیاب • Available Today',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.successTextColor(context),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: AppTheme.warningSurfaceColor(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '🔥 High Demand',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.warningTextColor(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded, size: 15, color: AppTheme.successTextColor(context)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.service.timeRange != null && widget.service.timeRange!.trim().isNotEmpty
                              ? 'Working Hours: ${widget.service.timeRange}'
                              : 'Standard Hours: Mon - Sat (09:00 AM - 06:00 PM)',
                          style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.textColor(context)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.bolt_rounded, size: 15, color: AppTheme.successTextColor(context)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Average response: Under 15 mins • Free cancellation support',
                          style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.mutedTextColor(context)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor(context),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: const Color(0xFFCAEEEF),
                      backgroundImage: ImageUtils.safeImageProvider(_providerImage),
                      child: ImageUtils.safeImageProvider(_providerImage) == null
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
                              fontSize: 14.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          ProviderTierBadge(
                            rating: widget.service.rating,
                            kycVerified: _trustSummary.isKycVerified,
                            skillTitle: _trustSummary.kycSkillTitle,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.chat_bubble_outline, color: AppTheme.accentColor(context)),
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
                      icon: Icon(Icons.call_outlined, color: AppTheme.accentColor(context)),
                      onPressed: () {
                        final phoneText = (_providerPhone != null && _providerPhone!.isNotEmpty)
                            ? 'Provider Phone: $_providerPhone'
                            : 'Direct phone hidden for privacy. Use Chat to connect.';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(phoneText)),
                        );
                      },
                    ),
                  ],
                ),
                ProviderPortfolioGallery(images: _trustSummary.portfolioImages),
              ],
            ),
          ),
        ),
    ],
  );
}

  bool _isBooking = false;
  String _selectedFrequency = 'One-Time';

  Future<void> _pickScheduleDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var safeInitial = _selectedDate ?? today;
    for (var i = 0; i < 14; i++) {
      final candidate = safeInitial.add(Duration(days: i));
      if (AppValidators.isWithinAvailableDays(widget.service.availableDays, candidate)) {
        safeInitial = candidate;
        break;
      }
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
      selectableDayPredicate: (d) =>
          AppValidators.isWithinAvailableDays(widget.service.availableDays, d),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        if (_selectedSlot != null) {
          final slotDt = AppValidators.parseSlotDateTime(picked, _selectedSlot!);
          if (slotDt == null || !AppValidators.isFutureSlot(slotDt)) {
            _selectedSlot = null;
          }
        }
      });
    }
  }

  Future<void> _pickScheduleSlot() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Hourly Time Slot',
              style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              _selectedDate != null
                  ? (widget.service.timeRange != null && widget.service.timeRange!.trim().isNotEmpty
                      ? 'Available (${widget.service.timeRange}) on ${DateFormat('dd MMM').format(_selectedDate!)}'
                      : 'Available slots for ${DateFormat('dd MMM yyyy').format(_selectedDate!)}')
                  : (widget.service.timeRange != null && widget.service.timeRange!.trim().isNotEmpty
                      ? 'Provider working hours: ${widget.service.timeRange}'
                      : 'Standard hourly slots (past slots today are disabled)'),
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppValidators.standardHourlySlots.map((slot) {
                final dateRef = _selectedDate ?? DateTime.now();
                final slotDt = AppValidators.parseSlotDateTime(dateRef, slot);
                final futureOk = slotDt != null &&
                    (_selectedDate != null
                        ? AppValidators.isFutureSlot(slotDt)
                        : true);
                final hoursOk = slotDt != null &&
                    AppValidators.isWithinWorkingHours(widget.service.timeRange, slotDt);
                final enabled = futureOk && hoursOk;
                final isSelected = _selectedSlot == slot;
                return ChoiceChip(
                  label: Text(
                    slot,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      color: !enabled
                          ? Colors.grey
                          : (isSelected ? Colors.white : const Color(0xFF00675B)),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: const Color(0xFF00675B),
                  backgroundColor: enabled ? AppTheme.mintSurfaceColor(context) : AppTheme.chipBgColor(context),
                  onSelected: enabled ? (_) => Navigator.pop(sheetCtx, slot) : null,
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _selectedSlot = selected);
    }
  }

  Widget _buildScheduleSection() {
    final dateText = _selectedDate != null
        ? DateFormat('dd MMM yyyy').format(_selectedDate!)
        : context.tx('Select Date');
    final timeText = _selectedSlot ?? context.tx('Select Time Slot');

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.tx('Preferred Schedule'),
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                // GAP 19: Estimated Duration
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.chipBgColor(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderColor(context)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.timer_outlined, size: 13, color: AppTheme.accentColor(context)),
                      const SizedBox(width: 4),
                      Text(
                        'Est. 1.5 - 2 Hrs',
                        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textColor(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickScheduleDate,
                    icon: Icon(Icons.calendar_today, size: 16, color: AppTheme.accentColor(context)),
                    label: Text(dateText, style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.textColor(context))),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickScheduleSlot,
                    icon: Icon(Icons.access_time, size: 16, color: AppTheme.accentColor(context)),
                    label: Text(timeText, style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.textColor(context))),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // GAP 21 & 22: Repeat Booking / Package Frequency
            Text(
              context.tx('Booking Plan / Frequency'),
              style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textColor(context)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(context.tx('One-Time'), style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  selected: _selectedFrequency == 'One-Time',
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  onSelected: (_) => setState(() => _selectedFrequency = 'One-Time'),
                ),
                ChoiceChip(
                  label: Text(context.tx('Weekly (-10%)'), style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  selected: _selectedFrequency == 'Weekly',
                  selectedColor: const Color(0xFF10B981).withValues(alpha: 0.2),
                  onSelected: (_) => setState(() => _selectedFrequency = 'Weekly'),
                ),
                ChoiceChip(
                  label: Text(context.tx('Monthly (-15%)'), style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  selected: _selectedFrequency == 'Monthly',
                  selectedColor: const Color(0xFF10B981).withValues(alpha: 0.2),
                  onSelected: (_) => setState(() => _selectedFrequency = 'Monthly'),
                ),
              ],
            ),
            if (_selectedFrequency != 'One-Time' && _selectedDate != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${AppStrings.tr('recurring_preview')}: ${AppValidators.generateRecurringDates(firstDate: _selectedDate!, frequency: _selectedFrequency).map((d) => DateFormat('dd MMM').format(d)).join(' → ')}',
                  style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF00675B)),
                ),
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
          context.tx('Customer Reviews'),
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold),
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
                  color: AppTheme.canvasColor(context),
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
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null && !currentUser.emailVerified) {
      try {
        await currentUser.reload();
      } catch (_) {}
      final refreshed = FirebaseAuth.instance.currentUser;
      if (refreshed != null && !refreshed.emailVerified) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Row(
              children: [
                const Icon(Icons.mark_email_unread_rounded, color: Colors.orange, size: 24),
                const SizedBox(width: 8),
                Text('Email Not Verified', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Text(
              'Your email (${refreshed.email ?? "your account"}) is not verified. Verifying your email secures your bookings and ensures you receive order confirmations.\n\nWould you like to resend the verification link or proceed?',
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  try {
                    await refreshed.sendEmailVerification();
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('Verification link sent to your email!')),
                      );
                    }
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text('Notice: $e')),
                      );
                    }
                  }
                  if (ctx.mounted) Navigator.pop(ctx, false);
                },
                child: Text('Resend Email', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: const Color(0xFF00675B))),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00675B),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Proceed', style: GoogleFonts.poppins(color: Colors.white)),
              ),
            ],
          ),
        );
        if (proceed != true) return;
      }
    }

    final slotDateTime = _validateSlotSelection();
    if (slotDateTime == null) return;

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
      final scheduledTime = _selectedSlot!;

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

      final planNote = _selectedFrequency != 'One-Time' ? ' [$_selectedFrequency]' : '';

      final bookingResult = await BookingBatchService().createRecurringOrSingleBooking(
        providerId: widget.service.providerId,
        serviceId: widget.service.id,
        title: '${widget.service.title}$planNote',
        price: widget.service.price,
        location: widget.service.location,
        description: widget.service.description,
        serviceImage: widget.service.imageBase64 ?? widget.service.imageUrl,
        firstDate: _selectedDate!,
        scheduledTime: scheduledTime,
        frequency: _selectedFrequency,
      );

      if (mounted) {
        final msg = bookingResult.scheduledCount > 1
            ? '${bookingResult.scheduledCount} recurring visits created! Proceed to payment.'
            : 'Booking Request Created! Please proceed to payment.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: const Color(0xFF00675B)),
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

  DateTime? _validateSlotSelection() {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null) {
      _showOrangeToast('Please sign in to book or add to your cart.');
      Navigator.pushNamed(context, '/login');
      return null;
    }
    if (currentUid == widget.service.providerId) {
      _showOrangeToast('Providers cannot book their own service listing.');
      return null;
    }
    if (_selectedDate == null || _selectedSlot == null) {
      _showOrangeToast('Please select your preferred date and time slot first.');
      return null;
    }
    final slotDt = AppValidators.parseSlotDateTime(_selectedDate!, _selectedSlot!);
    if (slotDt == null || !AppValidators.isFutureSlot(slotDt)) {
      _showOrangeToast('Selected time slot has already passed. Choose a future slot.');
      return null;
    }
    if (!AppValidators.isWithinAvailableDays(widget.service.availableDays, slotDt)) {
      _showOrangeToast('Provider only works on: ${widget.service.availableDays}.');
      return null;
    }
    if (!AppValidators.isWithinWorkingHours(widget.service.timeRange, slotDt)) {
      _showOrangeToast('Select a slot within provider hours (${widget.service.timeRange}).');
      return null;
    }
    return slotDt;
  }

  void _showOrangeToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.orange),
    );
  }

  Future<void> _handleAddToCart() async {
    final slotDt = _validateSlotSelection();
    if (slotDt == null) return;
    final dateStr = DateFormat('dd MMM yyyy').format(_selectedDate!);
    final taken = await _firestoreService.isTimeSlotTaken(
      widget.service.id,
      dateStr,
      _selectedSlot!,
    );
    if (taken) {
      if (mounted) _showOrangeToast('This slot is already booked. Pick another time.');
      return;
    }
    await CartService.instance.addItem(
      CartItem(
        id: '${widget.service.id}_${slotDt.millisecondsSinceEpoch}',
        serviceId: widget.service.id,
        providerId: widget.service.providerId,
        title: widget.service.title,
        categoryId: widget.service.categoryId,
        location: widget.service.location,
        description: widget.service.description,
        unitPrice: widget.service.price,
        scheduledDate: DateFormat('dd MMM yyyy').format(_selectedDate!),
        scheduledTime: _selectedSlot!,
        frequency: _selectedFrequency,
        serviceImage: widget.service.imageBase64 ?? widget.service.imageUrl,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Added to Service Cart!'),
          backgroundColor: const Color(0xFF00675B),
          action: SnackBarAction(
            label: 'VIEW CART',
            textColor: Colors.white,
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ),
      );
    }
  }

  Widget _buildBottomAction(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -5),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            SizedBox(
              height: 54,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF00675B),
                  side: const BorderSide(color: Color(0xFF00675B)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isBooking ? null : _handleAddToCart,
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                label: Text(AppStrings.tr('add_to_cart'), style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12.5)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AnimatedButton(
                onPressed: _isBooking ? () {} : _handleBookNow,
                text: _isBooking ? 'Processing / جاری ہے...' : AppStrings.tr('book_now'),
                color: const Color(0xFF00675B),
                height: 54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

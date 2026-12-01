import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class AppHelpCenter {
  static void show(BuildContext context, {bool isProvider = false}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _HelpCenterSheet(isProvider: isProvider),
    );
  }
}

class _HelpCenterSheet extends StatefulWidget {
  final bool isProvider;
  const _HelpCenterSheet({required this.isProvider});

  @override
  State<_HelpCenterSheet> createState() => _HelpCenterSheetState();
}

class _HelpCenterSheetState extends State<_HelpCenterSheet> {
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  final List<Map<String, String>> _customerFaqs = [
    {
      'q': 'How do I book a service?',
      'a': 'Browse categories or use search to find a verified service. Pick your preferred date & time slot on the service details screen and tap "Book Now".',
    },
    {
      'q': 'Which payment methods are supported?',
      'a': 'We support JazzCash, EasyPaisa, Bank Transfer / Raast, Debit/Credit Card, and Cash on Service. A 10% platform fee is automatically handled.',
    },
    {
      'q': 'Can I reschedule or cancel my booking?',
      'a': 'Yes! Open your Active Bookings screen. Tap "Reschedule" to pick a new date/time slot, or tap "Cancel" if your schedule changes.',
    },
    {
      'q': 'How do disputes & refunds work?',
      'a': 'If you face any issue with a service provider, tap the Flag icon on your booking card to file a complaint. The Admin mediates and processes refunds.',
    },
    {
      'q': 'How do Promo / Discount Vouchers work?',
      'a': 'At the Payment screen, enter your promo code (e.g. WELCOME10 for 10% off or ELITE500 for PKR 500 flat off) and tap "Apply".',
    },
  ];

  final List<Map<String, String>> _providerFaqs = [
    {
      'q': 'How do I add a new service?',
      'a': 'From your Provider Dashboard, tap "Add New Services". Fill in title, description, category, price, and upload an image under 500 KB.',
    },
    {
      'q': 'When will my service appear for customers?',
      'a': 'Once submitted, the Admin reviews and approves your service. You can track status under "Approve Services" in your dashboard.',
    },
    {
      'q': 'How do I get paid for my services?',
      'a': 'When a customer completes payment, 90% of the price is immediately credited to your provider earnings. You can view all transactions under "Payments".',
    },
    {
      'q': 'What is the Ad Boost feature?',
      'a': 'You can activate a 1-day, 7-day, or 30-day Ad Boost to feature your service at the top of customer search and category listings.',
    },
    {
      'q': 'How do I handle booking requests?',
      'a': 'Go to "Booking Details" to see pending, confirmed, and completed jobs. You can chat with customers directly inside the app.',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final faqs = widget.isProvider ? _providerFaqs : _customerFaqs;
    final filtered = faqs.where((f) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return f['q']!.toLowerCase().contains(q) || f['a']!.toLowerCase().contains(q);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(color: AppTheme.borderColor(context), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.help_center_rounded, color: AppTheme.accentColor(context), size: 24),
                    const SizedBox(width: 8),
                    Text(
                      widget.isProvider ? 'Provider Help Center' : 'Help & FAQ Center',
                      style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textColor(context)),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.close, size: 20, color: AppTheme.mutedTextColor(context)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
              style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.textColor(context)),
              decoration: InputDecoration(
                hintText: 'Search help topics...',
                hintStyle: GoogleFonts.poppins(fontSize: 13, color: AppTheme.mutedTextColor(context)),
                prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.accentColor(context)),
                isDense: true,
                filled: true,
                fillColor: AppTheme.canvasColor(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context))),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No matching help topics found.',
                        style: GoogleFonts.poppins(color: AppTheme.mutedTextColor(context)),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 8),
                      itemBuilder: (_, index) {
                        final item = filtered[index];
                        return ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                            item['q']!,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textColor(context),
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
                              child: Text(
                                item['a']!,
                                style: GoogleFonts.poppins(fontSize: 12.5, color: AppTheme.mutedTextColor(context), height: 1.5),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.mintSurfaceColor(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.accentColor(context).withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.support_agent_rounded, color: AppTheme.accentColor(context), size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Need Direct Support?', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppTheme.textColor(context))),
                        Text('Email: support@eliteservices.com', style: GoogleFonts.poppins(fontSize: 11.5, color: AppTheme.mutedTextColor(context))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

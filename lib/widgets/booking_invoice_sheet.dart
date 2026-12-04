import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/theme/app_theme.dart';
import 'package:elite_services_hub/utils/app_strings.dart';
import 'package:elite_services_hub/utils/file_export_helper.dart';
import 'package:elite_services_hub/utils/pdf_invoice_generator.dart';
import 'package:elite_services_hub/utils/validators.dart';

/// Pure invoice calculation and share-text data model used by [BookingInvoiceSheet].
class BookingInvoiceData {
  final String referenceId;
  final String serviceTitle;
  final String status;
  final String dateLabel;
  final String? scheduledLabel;
  final String? paymentMethod;
  final String? transactionRef;
  final String? promoCode;
  final double baseAmount;
  final double frequencyDiscount;
  final double discountAmount;
  final double walletDiscount;
  final double tipAmount;
  final double extraApprovedAmount;
  final String? extraQuoteNote;
  final double netTotal;
  final double platformFee;
  final double providerShare;
  final bool isBoost;
  final bool isTip;
  final DateTime? warrantyExpiresAt;

  /// Total customer payment including any post-booking provider bonus tip.
  double get grandTotal => netTotal + tipAmount;

  const BookingInvoiceData({
    required this.referenceId,
    required this.serviceTitle,
    required this.status,
    required this.dateLabel,
    this.scheduledLabel,
    this.paymentMethod,
    this.transactionRef,
    this.promoCode,
    required this.baseAmount,
    this.frequencyDiscount = 0,
    this.discountAmount = 0,
    this.walletDiscount = 0,
    this.tipAmount = 0,
    this.extraApprovedAmount = 0,
    this.extraQuoteNote,
    required this.netTotal,
    required this.platformFee,
    required this.providerShare,
    this.isBoost = false,
    this.isTip = false,
    this.warrantyExpiresAt,
  });

  factory BookingInvoiceData.fromBooking(Map<String, dynamic> b) {
    final base = AppValidators.extractNumericPrice((b['price'] ?? '0').toString());
    final freqDisc = double.tryParse((b['frequencyDiscount'] ?? 0).toString()) ?? 0;
    final discount = double.tryParse((b['discountAmount'] ?? 0).toString()) ?? 0;
    final walletDisc = double.tryParse((b['walletDiscount'] ?? 0).toString()) ?? 0;
    final tip = double.tryParse((b['tipAmount'] ?? 0).toString()) ?? 0;
    final quoteApproved = (b['extraQuoteStatus'] ?? '').toString() == 'Approved';
    final extra = quoteApproved
        ? (double.tryParse((b['extraQuoteAmount'] ?? 0).toString()) ?? 0)
        : 0.0;
    final subtotal = (base - freqDisc - discount - walletDisc);
    final total = (subtotal < 0 ? 0.0 : subtotal) + extra;
    final split = AppValidators.calculateCommissionSplit(total);
    final ts = b['timestamp'] as Timestamp?;
    final dateStr = ts != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(ts.toDate())
        : DateFormat('dd MMM yyyy').format(DateTime.now());
    final schedDate = b['scheduledDate']?.toString() ?? '';
    final schedTime = b['scheduledTime']?.toString() ?? '';
    final scheduled = schedDate.isNotEmpty ? '$schedDate $schedTime'.trim() : null;
    final wTs = b['warrantyExpiresAt'] as Timestamp?;

    return BookingInvoiceData(
      referenceId: (b['id'] ?? 'BKG').toString(),
      serviceTitle: (b['title'] ?? b['serviceTitle'] ?? 'Service Booking').toString(),
      status: (b['bookingStatus'] ?? b['status'] ?? 'Pending').toString(),
      dateLabel: dateStr,
      scheduledLabel: scheduled,
      paymentMethod: b['paymentMethod']?.toString(),
      transactionRef: b['transactionRef']?.toString(),
      promoCode: b['promoCode']?.toString(),
      baseAmount: base,
      frequencyDiscount: freqDisc,
      discountAmount: discount,
      walletDiscount: walletDisc,
      tipAmount: tip,
      extraApprovedAmount: extra,
      extraQuoteNote: quoteApproved ? b['extraQuoteNote']?.toString() : null,
      netTotal: total,
      platformFee: split.adminFee,
      providerShare: split.providerNet + tip,
      warrantyExpiresAt: wTs?.toDate(),
    );
  }

  factory BookingInvoiceData.fromTransaction(TransactionModel t) {
    final lowerTitle = t.title.toLowerCase();
    final isBoost = lowerTitle.startsWith('ad boost');
    final isTip = !isBoost &&
        (t.isTip ||
            (t.commissionRate != null && t.commissionRate == 0) ||
            lowerTitle.contains('tip'));
    final isRefund = t.status.trim().toLowerCase() == 'refunded';
    final gross = t.grossAmount ?? AppValidators.extractNumericPrice(t.amount);
    final split = AppValidators.calculateCommissionSplit(gross);
    final fee = isBoost
        ? gross
        : ((isTip || isRefund) ? 0.0 : (t.platformFee ?? split.adminFee));
    final net = isBoost
        ? 0.0
        : (isTip ? gross : (isRefund ? 0.0 : (t.providerEarning ?? split.providerNet)));

    return BookingInvoiceData(
      referenceId: (t.bookingId != null && t.bookingId!.isNotEmpty) ? t.bookingId! : t.id,
      serviceTitle: t.title,
      status: t.status,
      dateLabel: DateFormat('dd MMM yyyy, hh:mm a').format(t.timestamp),
      paymentMethod: t.paymentMethod,
      transactionRef: t.transactionRef,
      baseAmount: gross,
      netTotal: gross,
      platformFee: fee,
      providerShare: net,
      isBoost: isBoost,
      isTip: isTip,
    );
  }

  String buildShareText() {
    final lowerStatus = status.trim().toLowerCase();
    final isPending = lowerStatus.contains('pending') || lowerStatus.contains('unpaid');
    final totalLabel = lowerStatus == 'refunded'
        ? 'Refunded Amount'
        : (isPending ? 'Total Due' : 'Total Paid');
    final lines = <String>[
      'ELITE SERVICES HUB - DIGITAL RECEIPT',
      'Ref: $referenceId',
      'Service: $serviceTitle',
      'Status: $status',
      'Date: $dateLabel',
      if (scheduledLabel != null) 'Scheduled: $scheduledLabel',
      if (paymentMethod != null && paymentMethod!.isNotEmpty) 'Payment: $paymentMethod',
      if (transactionRef != null && transactionRef!.isNotEmpty) 'TID: $transactionRef',
      'Base Price: PKR ${baseAmount.toStringAsFixed(0)}',
      if (frequencyDiscount > 0)
        'Plan Discount: - PKR ${frequencyDiscount.toStringAsFixed(0)}',
      if (discountAmount > 0)
        'Promo (${promoCode ?? 'APPLIED'}): - PKR ${discountAmount.toStringAsFixed(0)}',
      if (walletDiscount > 0)
        'Wallet Credit: - PKR ${walletDiscount.toStringAsFixed(0)}',
      if (extraApprovedAmount > 0)
        'Approved Extra (${extraQuoteNote ?? 'Parts'}): + PKR ${extraApprovedAmount.toStringAsFixed(0)}',
      if (tipAmount > 0) 'Provider Tip (100%): + PKR ${tipAmount.toStringAsFixed(0)}',
      '$totalLabel: PKR ${grandTotal.toStringAsFixed(0)}',
      if (!isBoost && !isTip && lowerStatus != 'refunded')
        'Platform Fee (10%): PKR ${platformFee.toStringAsFixed(0)}',
      if (!isBoost && !isTip && lowerStatus != 'refunded')
        'Provider Net (90%): PKR ${providerShare.toStringAsFixed(0)}',
      if (isTip) 'Provider Tip Share (100%): PKR ${providerShare.toStringAsFixed(0)}',
      if (warrantyExpiresAt != null)
        'Warranty Valid Till: ${DateFormat('dd MMM yyyy').format(warrantyExpiresAt!)}',
    ];
    return lines.join('\n');
  }
}

/// Reusable Digital Invoice modal for both Bookings and Transactions across Customer/Provider views.
class BookingInvoiceSheet extends StatelessWidget {
  final BookingInvoiceData invoice;

  const BookingInvoiceSheet({super.key, required this.invoice});

  static Future<void> showFromBooking(BuildContext context, Map<String, dynamic> booking) {
    return _showDialog(context, BookingInvoiceData.fromBooking(booking));
  }

  static Future<void> showFromTransaction(BuildContext context, TransactionModel t) {
    return _showDialog(context, BookingInvoiceData.fromTransaction(t));
  }

  static Future<void> _showDialog(BuildContext context, BookingInvoiceData data) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: BookingInvoiceSheet(invoice: data),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPositive = ['completed', 'paid', 'confirmed', 'active']
        .contains(invoice.status.toLowerCase());
    final badgeColor = isPositive
        ? Colors.green.shade700
        : (invoice.status.toLowerCase() == 'cancelled' ||
                invoice.status.toLowerCase() == 'refunded'
            ? Colors.red.shade700
            : Colors.orange.shade800);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00675B).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF00675B), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tx('Digital Invoice'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      context.tx(invoice.status),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Ref ID: ${invoice.referenceId}',
                style: TextStyle(fontSize: 11.5, color: AppTheme.mutedTextColor(context)),
              ),
              const Divider(height: 18),
              _RowLine('Service', invoice.serviceTitle),
              _RowLine('Issued On', invoice.dateLabel),
              if (invoice.scheduledLabel != null)
                _RowLine('Scheduled', invoice.scheduledLabel!),
              if (invoice.paymentMethod != null && invoice.paymentMethod!.isNotEmpty)
                _RowLine('Payment Method', invoice.paymentMethod!),
              if (invoice.transactionRef != null && invoice.transactionRef!.isNotEmpty)
                _RowLine('Transaction ID', invoice.transactionRef!),
              const Divider(height: 16),
              _RowLine('Base Price', 'PKR ${invoice.baseAmount.toStringAsFixed(0)}'),
              if (invoice.frequencyDiscount > 0)
                _RowLine(
                  'Plan Discount',
                  '- PKR ${invoice.frequencyDiscount.toStringAsFixed(0)}',
                  valueColor: Colors.green.shade700,
                ),
              if (invoice.discountAmount > 0)
                _RowLine(
                  'Promo (${invoice.promoCode ?? 'Applied'})',
                  '- PKR ${invoice.discountAmount.toStringAsFixed(0)}',
                  valueColor: Colors.green.shade700,
                ),
              if (invoice.walletDiscount > 0)
                _RowLine(
                  'Wallet Credit Used',
                  '- PKR ${invoice.walletDiscount.toStringAsFixed(0)}',
                  valueColor: Colors.green.shade700,
                ),
              if (invoice.extraApprovedAmount > 0)
                _RowLine(
                  'Extra Parts (${invoice.extraQuoteNote ?? 'Approved'})',
                  '+ PKR ${invoice.extraApprovedAmount.toStringAsFixed(0)}',
                ),
              if (invoice.tipAmount > 0)
                _RowLine(
                  'Provider Bonus Tip (0% Fee)',
                  '+ PKR ${invoice.tipAmount.toStringAsFixed(0)}',
                  valueColor: Colors.teal.shade700,
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    invoice.tipAmount > 0 ? 'Total Paid' : 'Total Amount',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'PKR ${invoice.grandTotal.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF00675B),
                    ),
                  ),
                ],
              ),
              if (!invoice.isBoost && invoice.status.toLowerCase() != 'refunded') ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.canvasColor(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.borderColor(context)),
                  ),
                  child: Column(
                    children: invoice.isTip
                        ? [
                            const _RowLine('Platform Fee (Tip)', 'PKR 0 (0%)'),
                            _RowLine(
                              'Provider Tip (100%)',
                              'PKR ${invoice.providerShare.toStringAsFixed(0)}',
                              valueColor: const Color(0xFF00675B),
                            ),
                          ]
                        : [
                            _RowLine(
                              'Platform Fee (10%)',
                              'PKR ${invoice.platformFee.toStringAsFixed(0)}',
                            ),
                            _RowLine(
                              'Provider Net Share (90%)',
                              'PKR ${invoice.providerShare.toStringAsFixed(0)}',
                              valueColor: const Color(0xFF00675B),
                            ),
                          ],
                  ),
                ),
              ],
              if (invoice.warrantyExpiresAt != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.verified_user_outlined, size: 15, color: Colors.teal.shade700),
                    const SizedBox(width: 6),
                    Text(
                      '7-Day Warranty until ${DateFormat('dd MMM yyyy').format(invoice.warrantyExpiresAt!)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal.shade700,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: invoice.buildShareText()));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Receipt copied to clipboard!'),
                              backgroundColor: Color(0xFF00675B),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: Text(context.tx('Copy')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final bytes = PdfInvoiceGenerator.buildBookingPdfBytes(invoice);
                          final safeId = invoice.referenceId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
                          final result = await savePdfBytes(bytes, 'invoice_${safeId.isEmpty ? 'receipt' : safeId}.pdf');
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('PDF Invoice saved: $result'),
                                backgroundColor: const Color(0xFF00675B),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not save PDF: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 15),
                      label: Text(context.tx('Save PDF')),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00675B),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(context.tx('Close')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _RowLine(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: AppTheme.mutedTextColor(context)),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppTheme.textColor(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class Complaint {
  final String id;
  final String subject;
  final String bookingId;
  final String customerId;
  final String providerId;
  final String reason;
  final String? adminResponse;
  final String status;
  final String? serviceTitle;
  final String? evidenceImageBase64;
  final DateTime? createdAt;

  Complaint({
    required this.id,
    required this.subject,
    required this.bookingId,
    required this.customerId,
    required this.providerId,
    required this.reason,
    this.adminResponse,
    this.status = 'Open',
    this.serviceTitle,
    this.evidenceImageBase64,
    this.createdAt,
  });

  factory Complaint.fromJson(Map<String, dynamic> json, {String? docId}) {
    DateTime? parseDate(dynamic date) {
      if (date == null) return null;
      if (date is Timestamp) return date.toDate();
      if (date is String) return DateTime.tryParse(date);
      return null;
    }

    return Complaint(
      id: docId ?? json['complaint_id']?.toString() ?? json['id']?.toString() ?? '',
      subject: json['subject'] ?? '',
      bookingId: json['booking_id']?.toString() ?? '',
      customerId: json['customer_id']?.toString() ?? '',
      providerId: json['provider_id']?.toString() ?? '',
      reason: json['reason'] ?? '',
      adminResponse: json['admin_response'] ?? json['adminResponse'],
      status: json['status']?.toString() ?? 'Open',
      serviceTitle: json['service_title']?.toString() ?? json['serviceTitle']?.toString(),
      evidenceImageBase64: json['evidence_image_base64']?.toString(),
      createdAt: parseDate(json['created_at'] ?? json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'complaint_id': id,
    'subject': subject,
    'booking_id': bookingId,
    'customer_id': customerId,
    'provider_id': providerId,
    'reason': reason,
    'admin_response': adminResponse,
    'status': status,
    if (serviceTitle != null) 'service_title': serviceTitle,
    if (evidenceImageBase64 != null) 'evidence_image_base64': evidenceImageBase64,
  };
}

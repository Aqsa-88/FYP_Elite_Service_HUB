class Complaint {
  final String id;
  final String subject;
  final String bookingId;
  final String customerId;
  final String providerId;
  final String reason;
  final String? adminResponse;

  Complaint({
    required this.id,
    required this.subject,
    required this.bookingId,
    required this.customerId,
    required this.providerId,
    required this.reason,
    this.adminResponse,
  });

  factory Complaint.fromJson(Map<String, dynamic> json) {
    return Complaint(
      id: json['complaint_id']?.toString() ?? json['id']?.toString() ?? '',
      subject: json['subject'] ?? '',
      bookingId: json['booking_id']?.toString() ?? '',
      customerId: json['customer_id']?.toString() ?? '',
      providerId: json['provider_id']?.toString() ?? '',
      reason: json['reason'] ?? '',
      adminResponse: json['admin_response'] ?? json['adminResponse'],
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
  };
}

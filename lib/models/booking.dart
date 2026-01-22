class Booking {
  final String id;
  final String totalAmount;
  final String statusId;
  final String serviceId;
  final String customerId;
  final String providerId;
  final DateTime? createdAt;
  final DateTime? date;
  final String? paymentStatus;
  final String? cancelReason;

  Booking({
    required this.id,
    required this.totalAmount,
    required this.statusId,
    required this.serviceId,
    required this.customerId,
    required this.providerId,
    this.createdAt,
    this.date,
    this.paymentStatus,
    this.cancelReason,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['booking_id']?.toString() ?? json['id']?.toString() ?? '',
      totalAmount: json['total_amount']?.toString() ?? json['totalAmount']?.toString() ?? '',
      statusId: json['status_id']?.toString() ?? json['statusId']?.toString() ?? '',
      serviceId: json['service_id']?.toString() ?? json['serviceId']?.toString() ?? '',
      customerId: json['customer_id']?.toString() ?? json['customerId']?.toString() ?? '',
      providerId: json['provider_id']?.toString() ?? json['providerId']?.toString() ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      date: json['date'] != null ? DateTime.tryParse(json['date'].toString()) : null,
      paymentStatus: json['payment_status']?.toString(),
      cancelReason: json['cancel_reason']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'booking_id': id,
    'total_amount': totalAmount,
    'status_id': statusId,
    'service_id': serviceId,
    'customer_id': customerId,
    'provider_id': providerId,
    'created_at': createdAt?.toIso8601String(),
    'date': date?.toIso8601String(),
    'payment_status': paymentStatus,
    'cancel_reason': cancelReason,
  };
}

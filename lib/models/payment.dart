class Payment {
  final String id;
  final String amount;
  final String paymentTypeId;
  final DateTime paymentDate;
  final String status;
  final String bookingId;
  final String userId;

  Payment({
    required this.id,
    required this.amount,
    required this.paymentTypeId,
    required this.paymentDate,
    required this.status,
    required this.bookingId,
    required this.userId,
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['payment_id']?.toString() ?? json['id']?.toString() ?? '',
      amount: json['amount']?.toString() ?? '',
      paymentTypeId: json['payment_type_id']?.toString() ?? '',
      paymentDate: json['payment_date'] != null 
          ? DateTime.tryParse(json['payment_date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      status: json['status']?.toString() ?? '',
      bookingId: json['booking_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'payment_id': id,
    'amount': amount,
    'payment_type_id': paymentTypeId,
    'payment_date': paymentDate.toIso8601String(),
    'status': status,
    'booking_id': bookingId,
    'user_id': userId,
  };
}

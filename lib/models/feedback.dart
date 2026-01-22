class FeedbackModel {
  final String id;
  final double rating;
  final String comment;
  final DateTime? createdAt;
  final String bookingId;
  final String providerId;
  final String serviceId;
  final String? imageUrl;
  final String? imageBase64;

  FeedbackModel({
    required this.id,
    required this.rating,
    required this.comment,
    this.createdAt,
    required this.bookingId,
    required this.providerId,
    required this.serviceId,
    this.imageUrl,
    this.imageBase64,
  });

  factory FeedbackModel.fromJson(Map<String, dynamic> json) {
    return FeedbackModel(
      id: json['feedback_id']?.toString() ?? json['id']?.toString() ?? '',
      rating: double.tryParse(json['rating']?.toString() ?? '0') ?? 0,
      comment: json['comment'] ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      bookingId: json['booking_id']?.toString() ?? '',
      providerId: json['provider_id']?.toString() ?? '',
      serviceId: json['service_id']?.toString() ?? '',
      imageUrl: json['image_url'] ?? json['imageUrl'],
      imageBase64: json['image_base64'] ?? json['imageBase64'],
    );
  }

  Map<String, dynamic> toJson() => {
    'feedback_id': id,
    'rating': rating,
    'comment': comment,
    'created_at': createdAt?.toIso8601String(),
    'booking_id': bookingId,
    'provider_id': providerId,
    'service_id': serviceId,
    'image_url': imageUrl,
    'image_base64': imageBase64,
  };
}

import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackModel {
  final String id;
  final double rating;
  final String comment;
  final DateTime? createdAt;
  final String bookingId;
  final String providerId;
  final String serviceId;
  final String? customerId;
  final String? status;
  final String? providerReply;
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
    this.customerId,
    this.status,
    this.providerReply,
    this.imageUrl,
    this.imageBase64,
  });

  factory FeedbackModel.fromJson(Map<String, dynamic> json, {String? docId}) {
    final rawDate = json['created_at'];
    DateTime? parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString());
    }
    return FeedbackModel(
      id: docId ?? json['feedback_id']?.toString() ?? json['id']?.toString() ?? '',
      rating: double.tryParse(json['rating']?.toString() ?? '0') ?? 0,
      comment: json['comment'] ?? '',
      createdAt: parsedDate,
      bookingId: json['booking_id']?.toString() ?? '',
      providerId: json['provider_id']?.toString() ?? '',
      serviceId: json['service_id']?.toString() ?? '',
      customerId: json['customer_id']?.toString(),
      status: json['status']?.toString(),
      providerReply: json['provider_reply']?.toString(),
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
    if (customerId != null) 'customer_id': customerId,
    'status': status ?? 'Pending',
    if (providerReply != null) 'provider_reply': providerReply,
    'image_url': imageUrl,
    'image_base64': imageBase64,
  };
}

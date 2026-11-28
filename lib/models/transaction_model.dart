import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  final String id;
  final String title;
  final String amount;
  final DateTime timestamp;
  final String status;
  final String userId;
  final String? providerId;
  final String? bookingId;

  TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.timestamp,
    required this.status,
    required this.userId,
    this.providerId,
    this.bookingId,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json, String docId) {
    return TransactionModel(
      id: docId,
      title: json['title'] ?? '',
      amount: json['amount'] ?? '',
      timestamp: (json['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: json['status'] ?? 'Completed',
      userId: json['userId'] ?? '',
      providerId: json['providerId'],
      bookingId: json['bookingId'],
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'amount': amount,
    'timestamp': FieldValue.serverTimestamp(),
    'status': status,
    'userId': userId,
    if (providerId != null) 'providerId': providerId,
    'bookingId': bookingId,
  };
}

import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String userId;
  final String providerId;
  final String serviceId;
  final String title;
  final String price;
  final String location;
  final String description;
  final String bookingStatus; // 'Pending', 'Active', 'Cancelled', 'Completed'
  final String serviceImage;
  final DateTime timestamp;

  BookingModel({
    required this.id,
    required this.userId,
    required this.providerId,
    required this.serviceId,
    required this.title,
    required this.price,
    required this.location,
    required this.description,
    required this.bookingStatus,
    required this.serviceImage,
    required this.timestamp,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BookingModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      providerId: data['providerId'] ?? '',
      serviceId: data['serviceId'] ?? '',
      title: data['title'] ?? '',
      price: data['price'] ?? '',
      location: data['location'] ?? '',
      description: data['description'] ?? '',
      bookingStatus: data['bookingStatus'] ?? 'Pending',
      serviceImage: data['serviceImage'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'providerId': providerId,
      'serviceId': serviceId,
      'title': title,
      'price': price,
      'location': location,
      'description': description,
      'bookingStatus': bookingStatus,
      'serviceImage': serviceImage,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}

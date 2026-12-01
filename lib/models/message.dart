import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final String messageType; // text | image | document | location | call
  final String? mediaBase64;
  final String? fileName;
  final int? fileSizeBytes;
  final double? latitude;
  final double? longitude;
  final String? locationLabel;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.isRead = false,
    this.messageType = 'text',
    this.mediaBase64,
    this.fileName,
    this.fileSizeBytes,
    this.latitude,
    this.longitude,
    this.locationLabel,
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MessageModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] ?? false,
      messageType: (data['messageType'] ?? 'text').toString(),
      mediaBase64: data['mediaBase64']?.toString(),
      fileName: data['fileName']?.toString(),
      fileSizeBytes: int.tryParse((data['fileSizeBytes'] ?? '').toString()),
      latitude: double.tryParse((data['latitude'] ?? '').toString()),
      longitude: double.tryParse((data['longitude'] ?? '').toString()),
      locationLabel: data['locationLabel']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'messageType': messageType,
      if (mediaBase64 != null) 'mediaBase64': mediaBase64,
      if (fileName != null) 'fileName': fileName,
      if (fileSizeBytes != null) 'fileSizeBytes': fileSizeBytes,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (locationLabel != null) 'locationLabel': locationLabel,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoomModel {
  final String id;
  final List<String> users;
  final String lastMessage;
  final DateTime lastMessageTime;
  final String? serviceId;
  final String? serviceTitle;
  final String? serviceImage;
  final Map<String, int> unreadCount;
  final Map<String, bool> pinnedBy;
  final Map<String, dynamic>? userInfo;

  ChatRoomModel({
    required this.id,
    required this.users,
    required this.lastMessage,
    required this.lastMessageTime,
    this.serviceId,
    this.serviceTitle,
    this.serviceImage,
    required this.unreadCount,
    required this.pinnedBy,
    this.userInfo,
  });

  factory ChatRoomModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatRoomModel(
      id: doc.id,
      users: List<String>.from(data['users'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      serviceId: data['serviceId'],
      serviceTitle: data['serviceTitle'],
      serviceImage: data['serviceImage'],
      unreadCount: (data['unreadCount'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, (v as num).toInt())),
      pinnedBy: (data['pinnedBy'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, v as bool)),
      userInfo: data['userInfo'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'users': users,
      'lastMessage': lastMessage,
      'lastMessageTime': Timestamp.fromDate(lastMessageTime),
      'serviceId': serviceId,
      'serviceTitle': serviceTitle,
      'serviceImage': serviceImage,
      'unreadCount': unreadCount,
      'pinnedBy': pinnedBy,
      'userInfo': userInfo,
    };
  }
}

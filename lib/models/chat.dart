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
    final raw = doc.data();
    final data = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final rawUsers = data['users'] is List ? data['users'] as List : const [];
    final rawUnread = data['unreadCount'] is Map ? Map.from(data['unreadCount'] as Map) : const {};
    final rawPinned = data['pinnedBy'] is Map ? Map.from(data['pinnedBy'] as Map) : const {};
    return ChatRoomModel(
      id: doc.id,
      users: rawUsers.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList(),
      lastMessage: data['lastMessage']?.toString() ?? '',
      lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      serviceId: data['serviceId']?.toString(),
      serviceTitle: data['serviceTitle']?.toString(),
      serviceImage: data['serviceImage']?.toString(),
      unreadCount: rawUnread.map((k, v) => MapEntry(
        k.toString(),
        v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0,
      )),
      pinnedBy: rawPinned.map((k, v) => MapEntry(k.toString(), v == true)),
      userInfo: data['userInfo'] is Map ? Map<String, dynamic>.from(data['userInfo'] as Map) : null,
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

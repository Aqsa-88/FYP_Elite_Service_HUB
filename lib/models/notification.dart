class NotificationModel {
  final String id;
  final String? amount;
  final String notificationTypeId;
  final String title;
  final String message;
  final String userId;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    this.amount,
    required this.notificationTypeId,
    required this.title,
    required this.message,
    required this.userId,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['notification_id']?.toString() ?? json['id']?.toString() ?? '',
      amount: json['amount']?.toString(),
      notificationTypeId: json['notification_type_id']?.toString() ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      userId: json['user_id']?.toString() ?? '',
      isRead: json['is_read'] ?? json['isRead'] ?? false,
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'notification_id': id,
    'amount': amount,
    'notification_type_id': notificationTypeId,
    'title': title,
    'message': message,
    'user_id': userId,
    'is_read': isRead,
    'created_at': createdAt.toIso8601String(),
  };
}

import 'dart:convert';

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? password;
  final String roleId;
  final String? statusId;
  final DateTime? createdDate;
  final bool isActive;
  final String? profilePicture;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.password,
    required this.roleId,
    this.statusId,
    this.createdDate,
    this.isActive = true,
    this.profilePicture,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['user_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      password: json['password'],
      roleId: json['role_id']?.toString() ?? json['roleId']?.toString() ?? '',
      statusId: json['status_id']?.toString() ?? json['statusId']?.toString(),
      createdDate: json['created_date'] != null 
          ? DateTime.tryParse(json['created_date'].toString()) 
          : (json['createdDate'] != null ? DateTime.tryParse(json['createdDate'].toString()) : null),
      isActive: json['is_active'] ?? json['isActive'] ?? true,
      profilePicture: json['profile_picture'] ?? json['profilePicture'],
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': id,
    'name': name,
    'email': email,
    'phone': phone,
    if (password != null) 'password': password,
    'role_id': roleId,
    'status_id': statusId,
    'created_date': createdDate?.toIso8601String(),
    'is_active': isActive,
    'profile_picture': profilePicture,
  };
}

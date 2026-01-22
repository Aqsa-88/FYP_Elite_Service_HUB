class Role {
  final String id;
  final String roleType;

  Role({
    required this.id,
    required this.roleType,
  });

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(
      id: json['role_id']?.toString() ?? json['id']?.toString() ?? '',
      roleType: json['role_type'] ?? json['roleType'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'role_id': id,
    'role_type': roleType,
  };
}

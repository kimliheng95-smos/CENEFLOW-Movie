class UserModel {
  final int id;
  final String uuid;
  final String fullName;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final String preferredLanguage;
  final String status;
  final List<String> roles;

  const UserModel({
    required this.id,
    required this.uuid,
    required this.fullName,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.preferredLanguage = 'en',
    this.status = 'ACTIVE',
    this.roles = const [],
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        uuid: (json['uuid'] ?? '').toString(),
        fullName: (json['full_name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        phone: json['phone']?.toString(),
        avatarUrl: json['avatar_url']?.toString(),
        preferredLanguage: (json['preferred_language'] ?? 'en').toString(),
        status: (json['status'] ?? 'ACTIVE').toString(),
        roles: (json['roles'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'uuid': uuid,
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'avatar_url': avatarUrl,
        'preferred_language': preferredLanguage,
        'status': status,
        'roles': roles,
      };
}

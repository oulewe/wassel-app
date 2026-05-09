class UserModel {
  final String id;
  final String? email;
  final String? phone;
  final String? name;
  final DateTime createdAt;
  final bool isBanned;
  final String? role;

  UserModel({
    required this.id,
    this.email,
    this.phone,
    this.name,
    required this.createdAt,
    this.isBanned = false,
    this.role = 'customer',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      email: json['email'],
      phone: json['phone'],
      name: json['name'],
      createdAt: DateTime.parse(json['created_at']),
      isBanned: json['is_banned'] ?? false,
      role: json['role'] ?? 'customer',
    );
  }
}

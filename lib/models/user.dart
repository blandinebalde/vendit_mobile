class User {
  final int id;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? code;
  final String? address;
  final String? whatsapp;
  final String? avatarPath;
  final String role; // ADMIN, VENDEUR, USER
  final bool enabled;
  final double? creditBalance;

  User({
    required this.id,
    required this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.code,
    this.address,
    this.whatsapp,
    this.avatarPath,
    required this.role,
    this.enabled = true,
    this.creditBalance,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num).toInt(),
      email: json['email'] as String? ?? '',
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      phone: json['phone'] as String?,
      code: json['code'] as String?,
      address: json['address'] as String?,
      whatsapp: json['whatsapp'] as String?,
      avatarPath: json['avatarPath'] as String?,
      role: _roleFromJson(json['role']),
      enabled: json['enabled'] as bool? ?? true,
      creditBalance: (json['creditBalance'] as num?)?.toDouble(),
    );
  }

  static String _roleFromJson(dynamic role) {
    if (role == null) return 'USER';
    if (role is String) return role;
    if (role is Map && role['name'] != null) return role['name'] as String;
    return role.toString().toUpperCase();
  }

  String get displayName => '${firstName ?? ''} ${lastName ?? ''}'.trim().isEmpty ? email : '${firstName ?? ''} ${lastName ?? ''}'.trim();
  bool get isAdmin => role == 'ADMIN';
  bool get isVendeur => role == 'VENDEUR' || isAdmin;
}

import '../utils/json_utils.dart';

/// Akun pengguna yang login.
///
/// Role yang dikenali backend: `admin`, `mekanik`, dan `user` (pelanggan).
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final DateTime? createdAt;

  bool get isAdmin => role == 'admin';
  bool get isMechanic => role == 'mekanik';
  bool get isCustomer => role == 'user';

  String get roleLabel {
    if (isAdmin) return 'Admin Bengkel';
    if (isMechanic) return 'Mekanik';
    if (isCustomer) return 'Pelanggan';
    return 'Tanpa Role';
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: jsonInt(json['id']) ?? 0,
      name: jsonStringOrEmpty(json['name']),
      email: jsonStringOrEmpty(json['email']),
      role: jsonStringOrEmpty(json['role']),
      createdAt: jsonDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      };
}

/// Data yang dibutuhkan untuk dropdown pemilihan mekanik.
class MechanicModel {
  const MechanicModel({required this.id, required this.name, this.email});

  final int id;
  final String name;
  final String? email;

  factory MechanicModel.fromJson(Map<String, dynamic> json) {
    return MechanicModel(
      id: jsonInt(json['id']) ?? 0,
      name: jsonStringOrEmpty(json['name']),
      email: jsonString(json['email']),
    );
  }
}

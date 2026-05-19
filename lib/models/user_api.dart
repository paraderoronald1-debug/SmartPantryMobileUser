import 'package:flutter/foundation.dart';

/// API model for User (for API responses)
@immutable
class UserApi {
  final String id;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final bool isVerified;
  final String createdAt;

  const UserApi({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    required this.isVerified,
    required this.createdAt,
  });

  /// Create from JSON response (backend API)
  factory UserApi.fromJson(Map<String, dynamic> json) {
    return UserApi(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      isActive: json['is_active'] as bool? ?? true,
      isVerified: json['is_verified'] as bool? ?? false,
      createdAt: json['created_at'] as String,
    );
  }
}

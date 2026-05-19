import 'package:flutter/foundation.dart';

@immutable
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl = '',
    this.isVerified = false,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final String photoUrl;
  final bool isVerified;

  /// Create from JSON (from API response)
  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      uid: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String? ?? 'household_admin',
      photoUrl: json['photo_url'] as String? ?? '',
      isVerified: json['is_verified'] as bool? ?? false,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'id': uid,
    'name': name,
    'email': email,
    'role': role,
    'photo_url': photoUrl,
    'is_verified': isVerified,
  };

  /// Copy with modifications
  AppUser copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    String? photoUrl,
    bool? isVerified,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      photoUrl: photoUrl ?? this.photoUrl,
      isVerified: isVerified ?? this.isVerified,
    );
  }

  @override
  String toString() => 'AppUser(uid: $uid, email: $email, role: $role)';
}

import 'package:flutter/foundation.dart';
import '../services/supabase_response_utils.dart';

@immutable
class HouseholdMember {
  const HouseholdMember({
    required this.id,
    required this.householdId,
    required this.userId,
    required this.role,
    required this.joinedAt,
  });

  final String id;
  final String householdId;
  final String userId;
  final String role;
  final DateTime joinedAt;

  factory HouseholdMember.fromMap(Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is DateTime) {
        return value;
      }
      return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    }

    return HouseholdMember(
      id: (map['id'] ?? readNestedField(map, 'id', 'id'))?.toString() ?? '',
      householdId: (map['household_id'] ??
                  readNestedField(map, 'household_id', 'householdId'))
              ?.toString() ??
          '',
      userId: (map['user_id'] ?? readNestedField(map, 'user_id', 'userId'))
              ?.toString() ??
          '',
      role: (map['role'] ?? readNestedField(map, 'role', 'role'))?.toString() ??
          'member',
      joinedAt: readDate(map['joined_at'] ??
          map['joinedAt'] ??
          readNestedField(map, 'joined_at', 'joinedAt')),
    );
  }

  Map<String, dynamic> toSupabaseInsert() {
    return {
      'household_id': householdId,
      'user_id': userId,
      'role': role,
      'joined_at': joinedAt.toIso8601String(),
    };
  }
}

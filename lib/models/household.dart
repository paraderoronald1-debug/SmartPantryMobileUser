import 'package:flutter/foundation.dart';
import '../services/supabase_response_utils.dart';

@immutable
class Household {
  const Household({
    required this.id,
    required this.householdName,
    required this.adminId,
    required this.createdAt,
  });

  final String id;
  final String householdName;
  final String adminId;
  final DateTime createdAt;

  factory Household.fromMap(Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is DateTime) {
        return value;
      }
      return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    }

    // Support nested relationship responses, e.g. { 'households': { 'household_name': 'X' } }
    return Household(
      id: (map['id'] ?? readNestedField(map, 'id', 'id'))?.toString() ?? '',
      householdName: (map['household_name'] ??
                  readNestedField(map, 'household_name', 'householdName'))
              ?.toString() ??
          'Household',
      adminId: (map['admin_id'] ?? readNestedField(map, 'admin_id', 'adminId'))
              ?.toString() ??
          '',
      createdAt: readDate(map['created_at'] ??
          map['createdAt'] ??
          readNestedField(map, 'created_at', 'createdAt')),
    );
  }

  Map<String, dynamic> toSupabaseInsert() {
    return {'household_name': householdName.trim(), 'admin_id': adminId};
  }
}

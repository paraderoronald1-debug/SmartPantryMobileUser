import 'package:flutter/foundation.dart';
import '../services/supabase_response_utils.dart';

@immutable
class AlertModel {
  const AlertModel({
    required this.id,
    required this.householdId,
    required this.title,
    required this.message,
    required this.alertType,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String householdId;
  final String title;
  final String message;
  final String alertType;
  final bool isRead;
  final DateTime createdAt;

  factory AlertModel.fromMap(Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is DateTime) {
        return value;
      }
      return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    }

    return AlertModel(
      id: (map['id'] ?? readNestedField(map, 'id', 'id'))?.toString() ?? '',
      householdId: (map['household_id'] ??
                  readNestedField(map, 'household_id', 'householdId'))
              ?.toString() ??
          '',
      title: (map['title'] ?? readNestedField(map, 'title', 'title'))
              ?.toString() ??
          'Alert',
      message: (map['message'] ?? readNestedField(map, 'message', 'message'))
              ?.toString() ??
          '',
      alertType:
          (map['alert_type'] ?? readNestedField(map, 'alert_type', 'alertType'))
                  ?.toString() ??
              'system',
      isRead: (map['is_read'] ?? readNestedField(map, 'is_read', 'isRead'))
              as bool? ??
          false,
      createdAt: readDate(map['created_at'] ??
          map['createdAt'] ??
          readNestedField(map, 'created_at', 'createdAt')),
    );
  }

  Map<String, dynamic> toSupabaseInsert() {
    return {
      'household_id': householdId,
      'title': title.trim(),
      'message': message.trim(),
      'alert_type': alertType,
      'is_read': isRead,
    };
  }
}

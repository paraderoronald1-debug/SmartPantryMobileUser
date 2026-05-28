import '../services/supabase_response_utils.dart';

class PantryNotification {
  const PantryNotification({
    this.id = '',
    this.userId = '',
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String userId;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime createdAt;

  factory PantryNotification.fromMap(Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is DateTime) {
        return value;
      }

      return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    }

    return PantryNotification(
      id: (map['id'] ?? readNestedField(map, 'id', 'id'))?.toString() ?? '',
      userId: (map['user_id'] ?? readNestedField(map, 'user_id', 'userId'))
              ?.toString() ??
          '',
      title: (map['title'] ?? readNestedField(map, 'title', 'title'))
              ?.toString() ??
          'Pantry notification',
      message: (map['message'] ?? readNestedField(map, 'message', 'message'))
              ?.toString() ??
          '',
      type:
          (map['alert_type'] ?? readNestedField(map, 'alert_type', 'alertType'))
                  ?.toString() ??
              'system',
      isRead: (map['is_read'] ?? readNestedField(map, 'is_read', 'isRead'))
              as bool? ??
          false,
      createdAt: readDate(
          map['created_at'] ?? readNestedField(map, 'created_at', 'createdAt')),
    );
  }
}

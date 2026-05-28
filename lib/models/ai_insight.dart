import 'package:flutter/foundation.dart';

@immutable
class AiInsight {
  const AiInsight({
    required this.id,
    required this.householdId,
    required this.insightType,
    required this.title,
    required this.description,
    required this.createdAt,
  });

  final String id;
  final String householdId;
  final String insightType;
  final String title;
  final String description;
  final DateTime createdAt;

  factory AiInsight.fromMap(Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is DateTime) {
        return value;
      }
      return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    }

    return AiInsight(
      id: map['id']?.toString() ?? '',
      householdId: map['household_id']?.toString() ?? '',
      insightType: map['insight_type']?.toString() ?? 'general',
      title: map['title']?.toString() ?? 'Insight',
      description: map['description']?.toString() ?? '',
      createdAt: readDate(map['created_at'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toSupabaseInsert() {
    return {
      'household_id': householdId,
      'insight_type': insightType,
      'title': title.trim(),
      'description': description.trim(),
    };
  }
}

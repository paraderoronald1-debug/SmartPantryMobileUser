import 'package:flutter/foundation.dart';
import '../services/supabase_response_utils.dart';

@immutable
class GroceryBudget {
  const GroceryBudget({
    required this.id,
    required this.householdId,
    required this.monthlyBudget,
    required this.currentSpend,
    required this.month,
    required this.year,
    required this.createdAt,
  });

  final String id;
  final String householdId;
  final double monthlyBudget;
  final double currentSpend;
  final int month;
  final int year;
  final DateTime createdAt;

  factory GroceryBudget.fromMap(Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value is DateTime) {
        return value;
      }
      return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    }

    double readDouble(dynamic value) {
      if (value is num) {
        return value.toDouble();
      }
      return double.tryParse(value?.toString() ?? '') ?? 0.0;
    }

    return GroceryBudget(
      id: (map['id'] ?? readNestedField(map, 'id', 'id'))?.toString() ?? '',
      householdId: (map['household_id'] ??
                  readNestedField(map, 'household_id', 'householdId'))
              ?.toString() ??
          '',
      monthlyBudget: readDouble(map['monthly_budget'] ??
          readNestedField(map, 'monthly_budget', 'monthlyBudget')),
      currentSpend: readDouble(map['current_spend'] ??
          readNestedField(map, 'current_spend', 'currentSpend')),
      month: map['month'] as int? ??
          readNestedField(map, 'month', 'month') as int? ??
          0,
      year: map['year'] as int? ??
          readNestedField(map, 'year', 'year') as int? ??
          0,
      createdAt: readDate(map['created_at'] ??
          map['createdAt'] ??
          readNestedField(map, 'created_at', 'createdAt')),
    );
  }

  Map<String, dynamic> toSupabaseInsert() {
    return {
      'household_id': householdId,
      'monthly_budget': monthlyBudget,
      'current_spend': currentSpend,
      'month': month,
      'year': year,
    };
  }
}

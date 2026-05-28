import 'package:flutter/foundation.dart';
import '../services/supabase_response_utils.dart';

@immutable
class GroceryExpense {
  const GroceryExpense({
    required this.id,
    required this.householdId,
    required this.addedBy,
    required this.itemName,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.price,
    required this.purchaseDate,
    required this.createdAt,
  });

  final String id;
  final String householdId;
  final String addedBy;
  final String itemName;
  final String category;
  final double quantity;
  final String unit;
  final double price;
  final DateTime purchaseDate;
  final DateTime createdAt;

  factory GroceryExpense.fromMap(Map<String, dynamic> map) {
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

    return GroceryExpense(
      id: (map['id'] ?? readNestedField(map, 'id', 'id'))?.toString() ?? '',
      householdId: (map['household_id'] ??
                  readNestedField(map, 'household_id', 'householdId'))
              ?.toString() ??
          '',
      addedBy: (map['added_by'] ?? readNestedField(map, 'added_by', 'addedBy'))
              ?.toString() ??
          '',
      itemName:
          (map['item_name'] ?? readNestedField(map, 'item_name', 'itemName'))
                  ?.toString() ??
              'Expense',
      category:
          (map['category'] ?? readNestedField(map, 'category', 'category'))
                  ?.toString() ??
              'Other',
      quantity: readDouble(
          map['quantity'] ?? readNestedField(map, 'quantity', 'quantity')),
      unit: (map['unit'] ?? readNestedField(map, 'unit', 'unit'))?.toString() ??
          'pcs',
      price: readDouble(map['price'] ?? readNestedField(map, 'price', 'price')),
      purchaseDate: readDate(map['purchase_date'] ??
          map['purchaseDate'] ??
          readNestedField(map, 'purchase_date', 'purchaseDate')),
      createdAt: readDate(map['created_at'] ??
          map['createdAt'] ??
          readNestedField(map, 'created_at', 'createdAt')),
    );
  }

  Map<String, dynamic> toSupabaseInsert() {
    return {
      'household_id': householdId,
      'added_by': addedBy,
      'item_name': itemName.trim(),
      'category': category,
      'quantity': quantity,
      'unit': unit.trim(),
      'price': price,
      'purchase_date': purchaseDate.toIso8601String(),
    };
  }
}

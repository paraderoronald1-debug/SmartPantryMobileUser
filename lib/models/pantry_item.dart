import 'package:flutter/foundation.dart';
import '../services/supabase_response_utils.dart';

enum PantryStatus { fresh, expiringSoon, expired, lowStock }

@immutable
class PantryItem {
  const PantryItem({
    required this.itemId,
    required this.householdId,
    required this.addedBy,
    required this.itemName,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.expirationDate,
    required this.price,
    required this.status,
    required this.createdAt,
  });

  final String itemId;
  final String householdId;
  final String addedBy;
  final String itemName;
  final String category;
  final double quantity;
  final String unit;
  final DateTime expirationDate;
  final double price;
  final PantryStatus status;
  final DateTime createdAt;

  String get name => itemName;

  int get daysUntilExpiry {
    final today = _dateOnly(DateTime.now());
    return _dateOnly(expirationDate).difference(today).inDays;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static PantryStatus evaluateStatus({
    required double quantity,
    required DateTime expirationDate,
    double lowStockThreshold = 3,
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final expiry = _dateOnly(expirationDate);

    if (expiry.isBefore(today)) {
      return PantryStatus.expired;
    }

    if (quantity <= lowStockThreshold) {
      return PantryStatus.lowStock;
    }

    if (expiry.difference(today).inDays <= 7) {
      return PantryStatus.expiringSoon;
    }

    return PantryStatus.fresh;
  }

  PantryItem copyWith({
    String? itemId,
    String? householdId,
    String? addedBy,
    String? itemName,
    String? category,
    double? quantity,
    String? unit,
    DateTime? expirationDate,
    double? price,
    PantryStatus? status,
    DateTime? createdAt,
  }) {
    return PantryItem(
      itemId: itemId ?? this.itemId,
      householdId: householdId ?? this.householdId,
      addedBy: addedBy ?? this.addedBy,
      itemName: itemName ?? this.itemName,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      expirationDate: expirationDate ?? this.expirationDate,
      price: price ?? this.price,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': itemId,
      'household_id': householdId,
      'added_by': addedBy,
      'item_name': itemName.trim(),
      'category': category,
      'quantity': quantity,
      'unit': unit,
      'expiration_date': expirationDate.toIso8601String(),
      'price': price,
      'status': status.dbValue,
      'created_at': createdAt.toIso8601String(),
    };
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
      'expiration_date': _dateOnly(expirationDate).toIso8601String(),
      'status': status.dbValue,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toSupabaseUpdate() {
    return {
      'added_by': addedBy,
      'item_name': itemName.trim(),
      'category': category,
      'quantity': quantity,
      'unit': unit.trim(),
      'price': price,
      'expiration_date': _dateOnly(expirationDate).toIso8601String(),
      'status': status.dbValue,
    };
  }

  factory PantryItem.fromMap(Map<String, dynamic> map) {
    DateTime readDate(dynamic value) {
      if (value == null) {
        return DateTime.now();
      }

      if (value is DateTime) {
        return value;
      }

      return DateTime.tryParse(value.toString()) ?? DateTime.now();
    }

    double readDouble(dynamic value) {
      if (value is num) {
        return value.toDouble();
      }

      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    String? readString(String snakeCase, String camelCase) {
      final value = map[snakeCase] ??
          map[camelCase] ??
          readNestedField(map, snakeCase, camelCase);
      return value?.toString();
    }

    final quantity = readDouble(map['quantity']);
    final expirationDate =
        readDate(map['expiration_date'] ?? map['expirationDate']);
    final status = PantryStatusX.fromDatabaseValue(
      map['status']?.toString(),
      fallback: evaluateStatus(
        quantity: quantity,
        expirationDate: expirationDate,
      ),
    );

    return PantryItem(
      itemId: readString('id', 'itemId') ?? '',
      householdId: readString('household_id', 'householdId') ?? '',
      addedBy: readString('added_by', 'addedBy') ?? '',
      itemName: readString('item_name', 'itemName') ?? 'Unnamed item',
      category: map['category']?.toString() ?? 'Other',
      quantity: quantity,
      unit: map['unit']?.toString() ?? 'pcs',
      expirationDate: expirationDate,
      price: readDouble(map['price'] ?? map['price']),
      status: status,
      createdAt: readDate(map['created_at'] ?? map['createdAt']),
    );
  }

  @override
  String toString() {
    return 'PantryItem(itemName: $itemName, quantity: $quantity)';
  }
}

extension PantryStatusX on PantryStatus {
  String get dbValue {
    return switch (this) {
      PantryStatus.fresh => 'fresh',
      PantryStatus.expiringSoon => 'expiring_soon',
      PantryStatus.expired => 'expired',
      PantryStatus.lowStock => 'low_stock',
    };
  }

  String get label {
    return switch (this) {
      PantryStatus.fresh => 'Fresh',
      PantryStatus.expiringSoon => 'Expiring Soon',
      PantryStatus.expired => 'Expired',
      PantryStatus.lowStock => 'Low Stock',
    };
  }

  static PantryStatus fromDatabaseValue(
    String? value, {
    PantryStatus fallback = PantryStatus.fresh,
  }) {
    return switch (value) {
      'fresh' => PantryStatus.fresh,
      'expiring_soon' || 'expiringSoon' => PantryStatus.expiringSoon,
      'expired' => PantryStatus.expired,
      'low_stock' || 'lowStock' => PantryStatus.lowStock,
      _ => fallback,
    };
  }
}

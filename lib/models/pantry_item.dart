import 'package:flutter/foundation.dart';

enum PantryStatus { fresh, expiringSoon, expired, lowStock }

@immutable
class PantryItem {
  const PantryItem({
    required this.itemId,
    required this.userId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.expirationDate,
    required this.purchaseDate,
    required this.price,
    required this.status,
    required this.createdAt,
    this.imageUrl,
    this.barcode,
  });

  final String itemId;
  final String userId;
  final String name;
  final String category;
  final double quantity;
  final String unit;
  final DateTime expirationDate;
  final DateTime purchaseDate;
  final double price;
  final String? imageUrl;
  final String? barcode;
  final PantryStatus status;
  final DateTime createdAt;

  int get daysUntilExpiry => expirationDate.difference(DateTime.now()).inDays;

  PantryItem copyWith({
    String? itemId,
    String? userId,
    String? name,
    String? category,
    double? quantity,
    String? unit,
    DateTime? expirationDate,
    DateTime? purchaseDate,
    double? price,
    String? imageUrl,
    String? barcode,
    PantryStatus? status,
    DateTime? createdAt,
  }) {
    return PantryItem(
      itemId: itemId ?? this.itemId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      expirationDate: expirationDate ?? this.expirationDate,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      barcode: barcode ?? this.barcode,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'userId': userId,
      'name': name.trim(),
      'category': category,
      'quantity': quantity,
      'unit': unit,
      'expirationDate': expirationDate.toIso8601String(),
      'purchaseDate': purchaseDate.toIso8601String(),
      'price': price,
      'imageUrl': imageUrl,
      'barcode': barcode,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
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

    return PantryItem(
      itemId: map['itemId']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Unnamed item',
      category: map['category']?.toString() ?? 'Other',
      quantity: readDouble(map['quantity']),
      unit: map['unit']?.toString() ?? 'pcs',
      expirationDate: readDate(map['expirationDate']),
      purchaseDate: readDate(map['purchaseDate']),
      price: readDouble(map['price']),
      imageUrl: map['imageUrl']?.toString(),
      barcode: map['barcode']?.toString(),
      status: PantryStatus.values.firstWhere(
        (status) => status.name == map['status'],
        orElse: () => PantryStatus.fresh,
      ),
      createdAt: readDate(map['createdAt']),
    );
  }

  @override
  String toString() {
    return 'PantryItem(name: $name, quantity: $quantity)';
  }
}

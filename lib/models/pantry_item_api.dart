import 'package:flutter/foundation.dart';

/// API model for Pantry Item
@immutable
class PantryItemApi {
  final String id;
  final String userId;
  final String name;
  final String category;
  final double quantity;
  final String unit;
  final String expirationDate;
  final String purchaseDate;
  final double estimatedPrice;
  final String? barcode;
  final String? imageUrl;
  final double lowStockThreshold;
  final String status;
  final String createdAt;
  final String updatedAt;

  const PantryItemApi({
    required this.id,
    required this.userId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.expirationDate,
    required this.purchaseDate,
    required this.estimatedPrice,
    this.barcode,
    this.imageUrl,
    required this.lowStockThreshold,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from JSON response (backend API)
  factory PantryItemApi.fromJson(Map<String, dynamic> json) {
    return PantryItemApi(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String,
      expirationDate: json['expiration_date'] as String,
      purchaseDate: json['purchase_date'] as String,
      estimatedPrice: (json['estimated_price'] as num).toDouble(),
      barcode: json['barcode'] as String?,
      imageUrl: json['image_url'] as String?,
      lowStockThreshold: (json['low_stock_threshold'] as num).toDouble(),
      status: json['status'] as String,
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String,
    );
  }

  /// Convert to JSON for API requests
  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'quantity': quantity,
    'unit': unit,
    'expiration_date': expirationDate,
    'purchase_date': purchaseDate,
    'estimated_price': estimatedPrice,
    'barcode': barcode,
    'image_url': imageUrl,
    'low_stock_threshold': lowStockThreshold,
  };
}

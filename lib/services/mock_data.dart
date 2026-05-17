import '../models/analytics_summary.dart';
import '../models/app_user.dart';
import '../models/notification_model.dart';
import '../models/pantry_item.dart';

class MockData {
  static const user = AppUser(
    uid: 'demo-household',
    name: 'Ronald',
    email: 'admin@smartpantry.app',
    role: 'Household Admin',
  );

  static List<PantryItem> pantryItems() {
    final now = DateTime.now();
    return [
      PantryItem(
        itemId: 'milk',
        userId: user.uid,
        name: 'Milk',
        category: 'Dairy',
        quantity: 2,
        unit: 'cartons',
        expirationDate: now.add(const Duration(days: 3)),
        purchaseDate: now.subtract(const Duration(days: 4)),
        price: 180,
        status: PantryStatus.expiringSoon,
        createdAt: now.subtract(const Duration(days: 4)),
        barcode: '480000000001',
      ),
      PantryItem(
        itemId: 'rice',
        userId: user.uid,
        name: 'Rice',
        category: 'Grains',
        quantity: 12,
        unit: 'kg',
        expirationDate: now.add(const Duration(days: 90)),
        purchaseDate: now.subtract(const Duration(days: 15)),
        price: 780,
        status: PantryStatus.fresh,
        createdAt: now.subtract(const Duration(days: 15)),
      ),
      PantryItem(
        itemId: 'banana',
        userId: user.uid,
        name: 'Banana',
        category: 'Fruit',
        quantity: 5,
        unit: 'pcs',
        expirationDate: now.add(const Duration(days: 1)),
        purchaseDate: now.subtract(const Duration(days: 5)),
        price: 95,
        status: PantryStatus.expiringSoon,
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      PantryItem(
        itemId: 'eggs',
        userId: user.uid,
        name: 'Eggs',
        category: 'Protein',
        quantity: 4,
        unit: 'pcs',
        expirationDate: now.add(const Duration(days: 8)),
        purchaseDate: now.subtract(const Duration(days: 3)),
        price: 140,
        status: PantryStatus.lowStock,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      PantryItem(
        itemId: 'greens',
        userId: user.uid,
        name: 'Leafy Greens',
        category: 'Vegetables',
        quantity: 1,
        unit: 'bundle',
        expirationDate: now.subtract(const Duration(days: 1)),
        purchaseDate: now.subtract(const Duration(days: 7)),
        price: 75,
        status: PantryStatus.expired,
        createdAt: now.subtract(const Duration(days: 7)),
      ),
    ];
  }

  static const analytics = AnalyticsSummary(
    totalSpend: 7650,
    wasteScore: 72,
    budgetSaved: 1250,
    monthlyPrediction: 8900,
  );

  static const spendingTrend = [
    ChartPoint('Jan', 6800),
    ChartPoint('Feb', 7200),
    ChartPoint('Mar', 6900),
    ChartPoint('Apr', 8100),
    ChartPoint('May', 7650),
    ChartPoint('Jun', 8900),
  ];

  static const wasteDistribution = [
    ChartPoint('Vegetables', 34),
    ChartPoint('Dairy', 28),
    ChartPoint('Fruit', 22),
    ChartPoint('Protein', 16),
  ];

  static const consumption = [
    ChartPoint('Rice', 18),
    ChartPoint('Eggs', 14),
    ChartPoint('Milk', 11),
    ChartPoint('Oil', 8),
    ChartPoint('Vegetables', 6),
  ];

  static const savings = [
    ChartPoint('Jan', 600),
    ChartPoint('Feb', 740),
    ChartPoint('Mar', 850),
    ChartPoint('Apr', 1100),
    ChartPoint('May', 1250),
  ];

  static List<PantryNotification> notifications() => [
    PantryNotification(
      title: 'Milk expires soon',
      message: 'Use milk within 3 days to avoid waste.',
      type: 'expiration',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    PantryNotification(
      title: 'Eggs are low stock',
      message: 'Only 4 pcs remaining. Add to next essentials list.',
      type: 'low_stock',
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
  ];
}

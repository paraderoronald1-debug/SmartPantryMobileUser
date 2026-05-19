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
      ),
    ];
  }

  static List<PantryNotification> notifications() {
    return [
      PantryNotification(
        title: 'Milk expires soon',
        message: 'Use milk within 3 days.',
        type: 'expiration',
        createdAt: DateTime.now(),
      ),
    ];
  }

  static const analytics = AnalyticsSummary(
    totalSpend: 7650,
    wasteScore: 72,
    budgetSaved: 1250,
    monthlyPrediction: 8900,
  );
}

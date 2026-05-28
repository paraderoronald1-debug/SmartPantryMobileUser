import '../models/notification_model.dart';
import '../models/pantry_item.dart';

class NotificationService {
  Future<void> initialize() async {}

  List<String> expirationAlerts(List<PantryItem> items) {
    final alerts = <String>[];

    for (final item in items) {
      if (item.status == PantryStatus.expired) {
        alerts.add('${item.name} has expired.');
      }

      if (item.status == PantryStatus.expiringSoon) {
        alerts.add('${item.name} expires soon.');
      }
    }

    return alerts;
  }

  List<PantryNotification> pantryNotifications(List<PantryItem> items) {
    final now = DateTime.now();

    return [
      for (final item in items)
        if (item.status == PantryStatus.expired)
          PantryNotification(
            title: '${item.name} expired',
            message: 'Remove or replace this item before planning meals.',
            type: 'expiration',
            createdAt: now,
          )
        else if (item.status == PantryStatus.expiringSoon)
          PantryNotification(
            title: '${item.name} expires soon',
            message: 'Use this item within ${item.daysUntilExpiry} days.',
            type: 'expiration',
            createdAt: now,
          )
        else if (item.status == PantryStatus.lowStock)
          PantryNotification(
            title: '${item.name} is low stock',
            message: 'Current quantity is ${item.quantity} ${item.unit}.',
            type: 'low_stock',
            createdAt: now,
          ),
    ];
  }
}

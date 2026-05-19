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
}

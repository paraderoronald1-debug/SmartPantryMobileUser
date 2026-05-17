import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../core/firebase_bootstrap.dart';
import '../models/pantry_item.dart';

class NotificationService {
  Future<void> initialize() async {
    if (!FirebaseBootstrap.configured) return;
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    if (kIsWeb) return;
    await messaging.getToken();
  }

  List<String> expirationAlerts(List<PantryItem> items) {
    return items
        .where(
          (item) =>
              item.daysUntilExpiry <= 7 || item.status == PantryStatus.lowStock,
        )
        .map((item) {
          if (item.status == PantryStatus.lowStock) {
            return '${item.name} is low stock.';
          }
          if (item.daysUntilExpiry < 0) return '${item.name} is expired.';
          return '${item.name} expires in ${item.daysUntilExpiry} days.';
        })
        .toList();
  }
}

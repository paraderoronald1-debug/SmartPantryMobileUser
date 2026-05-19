import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_model.dart';
import '../services/mock_data.dart';

final notificationsProvider = Provider<List<PantryNotification>>((ref) {
  return MockData.notifications();
});

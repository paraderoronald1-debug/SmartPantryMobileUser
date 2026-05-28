import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_model.dart';
import 'app_providers.dart';

final notificationsProvider =
    StreamProvider.autoDispose<List<PantryNotification>>((ref) {
  final householdId = ref.watch(
    currentHouseholdProvider.select((value) => value.asData?.value?.id),
  );

  if (householdId == null || householdId.isEmpty) {
    return Stream.value(const <PantryNotification>[]);
  }

  return ref.read(alertRepositoryProvider).watchAlerts(householdId);
});

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/analytics_summary.dart';
import '../models/app_user.dart';
import '../models/notification_model.dart';
import '../models/pantry_item.dart';
import '../services/ai_insight_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/mock_data.dart';
import '../services/notification_service.dart';

class ValueController<T> extends Notifier<T> {
  ValueController(this._initialValue);

  final T _initialValue;

  @override
  T build() => _initialValue;

  void set(T value) => state = value;

  void update(T Function(T current) update) => state = update(state);
}

final darkModeProvider = NotifierProvider<ValueController<bool>, bool>(
  () => ValueController(false),
);
final sessionProvider = NotifierProvider<ValueController<bool>, bool>(
  () => ValueController(true),
);
final selectedIndexProvider = NotifierProvider<ValueController<int>, int>(
  () => ValueController(0),
);
final currentUserProvider = Provider<AppUser>((ref) => MockData.user);
final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  final service = FirestoreService();
  unawaited(service.configureOfflineCache());
  ref.onDispose(service.dispose);
  return service;
});
final aiInsightServiceProvider = Provider<AiInsightService>(
  (ref) => AiInsightService(),
);
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

final pantryItemsProvider = StreamProvider<List<PantryItem>>((ref) {
  final user = ref.watch(currentUserProvider);
  return ref.watch(firestoreServiceProvider).watchPantryItems(user.uid);
});

final analyticsProvider = StreamProvider<AnalyticsSummary>((ref) {
  final user = ref.watch(currentUserProvider);
  return ref.watch(firestoreServiceProvider).watchAnalytics(user.uid);
});

final notificationsProvider = StreamProvider<List<PantryNotification>>((ref) {
  final user = ref.watch(currentUserProvider);
  return ref.watch(firestoreServiceProvider).watchNotifications(user.uid);
});

final categoryFilterProvider =
    NotifierProvider<ValueController<String>, String>(
      () => ValueController('All'),
    );
final statusFilterProvider = NotifierProvider<ValueController<String>, String>(
  () => ValueController('All'),
);
final searchProvider = NotifierProvider<ValueController<String>, String>(
  () => ValueController(''),
);
final budgetPlanProvider =
    NotifierProvider<ValueController<List<String>>, List<String>>(
      () => ValueController(const [
        'Reuse pantry stock before reordering.',
        'Prioritize rice, eggs, vegetables, and cooking oil.',
        'Delay non-essential snacks until next week.',
      ]),
    );

final currencyProvider = NotifierProvider<ValueController<String>, String>(
  () => ValueController('PHP'),
);
final expirationNotificationsProvider =
    NotifierProvider<ValueController<bool>, bool>(() => ValueController(true));
final stockNotificationsProvider =
    NotifierProvider<ValueController<bool>, bool>(() => ValueController(true));
final budgetNotificationsProvider =
    NotifierProvider<ValueController<bool>, bool>(() => ValueController(true));

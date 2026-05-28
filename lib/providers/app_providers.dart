import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../models/household.dart';
import '../services/ai_repository.dart';
import '../services/alert_repository.dart';
import '../services/auth_service.dart';
import '../services/analytics_repository.dart';
import '../services/budget_repository.dart';
import '../services/household_repository.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

class ValueController<T> extends Notifier<T> {
  ValueController(this._initialValue, {FutureOr<void> Function(T value)? onSet})
      : _onSet = onSet;

  final T _initialValue;
  final FutureOr<void> Function(T value)? _onSet;

  @override
  T build() => _initialValue;

  void set(T value) {
    state = value;
    final result = _onSet?.call(value);
    if (result is Future<void>) {
      unawaited(result);
    }
  }

  void update(T Function(T current) callback) {
    state = callback(state);
  }
}

// ============================================================================
// SERVICE PROVIDERS
// ============================================================================

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => throw UnimplementedError(
    'settingsServiceProvider must be overridden in main.dart',
  ),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

final alertRepositoryProvider = Provider<AlertRepository>(
  (ref) => AlertRepository(Supabase.instance.client),
);

final householdRepositoryProvider = Provider<HouseholdRepository>(
  (ref) => HouseholdRepository(Supabase.instance.client),
);

final analyticsRepositoryProvider = Provider<AnalyticsRepository>(
  (ref) => AnalyticsRepository(Supabase.instance.client),
);

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(Supabase.instance.client),
);

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => AiRepository(
    Supabase.instance.client,
    ref.read(alertRepositoryProvider),
  ),
);

// ============================================================================
// JOIN HOUSEHOLD PROVIDERS
// ============================================================================

final joinHouseholdProvider =
    AsyncNotifierProvider.autoDispose<JoinHouseholdNotifier, void>(
  () => JoinHouseholdNotifier(),
);

class JoinHouseholdNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> joinHousehold(String inviteCode, String userId) async {
    final code = inviteCode.trim();
    if (code.isEmpty) {
      throw Exception('Invite code can not be empty.');
    }

    state = const AsyncValue.loading();
    await ref
        .read(householdRepositoryProvider)
        .joinHouseholdByInviteCode(inviteCode: code, userId: userId);
    ref.invalidate(currentHouseholdProvider);
    state = const AsyncValue.data(null);
  }
}

// ============================================================================
// AUTH STATE PROVIDERS
// ============================================================================

final authStateProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

final sessionProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (value) => value.session != null,
    loading: () => Supabase.instance.client.auth.currentSession != null,
    error: (error, stack) => false,
  );
});

final currentUserProvider = Provider<AppUser>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.when(
    data: (value) => value.session?.user,
    loading: () => Supabase.instance.client.auth.currentUser,
    error: (error, stack) => Supabase.instance.client.auth.currentUser,
  );

  if (user == null) {
    return const AppUser(uid: '', name: 'Guest', email: '', role: '');
  }

  return AppUser(
    uid: user.id,
    name: user.userMetadata?['name']?.toString() ??
        user.email ??
        'Smart Pantry User',
    email: user.email ?? '',
    role: 'User',
    photoUrl: user.userMetadata?['avatar_url']?.toString() ?? '',
    isVerified: user.emailConfirmedAt != null,
  );
});

final currentHouseholdProvider = FutureProvider.autoDispose<Household?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user.uid.isEmpty) {
    return Future.value(null);
  }
  return ref.read(householdRepositoryProvider).fetchHouseholdForUser(user.uid);
});

final darkModeProvider = NotifierProvider<ValueController<bool>, bool>(
  () => ValueController(false),
);

// ============================================================================
// UI STATE PROVIDERS
// ============================================================================

final selectedIndexProvider =
    NotifierProvider.autoDispose<ValueController<int>, int>(
  () => ValueController(0),
);

final categoryFilterProvider =
    NotifierProvider.autoDispose<ValueController<String>, String>(
  () => ValueController('All'),
);

final statusFilterProvider =
    NotifierProvider.autoDispose<ValueController<String>, String>(
  () => ValueController('All'),
);

final searchProvider =
    NotifierProvider.autoDispose<ValueController<String>, String>(
  () => ValueController(''),
);

// ============================================================================
// SETTINGS PROVIDERS
// ============================================================================

final currencyProvider = NotifierProvider<ValueController<String>, String>(
  () => ValueController('PHP'),
);

final expirationNotificationsProvider =
    NotifierProvider<ValueController<bool>, bool>(() => ValueController(true));

final stockNotificationsProvider =
    NotifierProvider<ValueController<bool>, bool>(() => ValueController(true));

final budgetNotificationsProvider =
    NotifierProvider<ValueController<bool>, bool>(() => ValueController(true));

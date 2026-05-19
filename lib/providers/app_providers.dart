import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

class ValueController<T> extends Notifier<T> {
  ValueController(this._initialValue);

  final T _initialValue;

  @override
  T build() => _initialValue;

  void set(T value) {
    state = value;
  }

  void update(T Function(T current) callback) {
    state = callback(state);
  }
}

// ============================================================================
// SERVICE PROVIDERS
// ============================================================================

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => throw UnimplementedError(
    'settingsServiceProvider must be overridden in main.dart',
  ),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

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
    error: (_, _) => false,
  );
});

final currentUserProvider = Provider<AppUser>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.when(
    data: (value) => value.session?.user,
    loading: () => Supabase.instance.client.auth.currentUser,
    error: (_, _) => Supabase.instance.client.auth.currentUser,
  );

  if (user == null) {
    return const AppUser(uid: '', name: 'Guest', email: '', role: '');
  }

  return AppUser(
    uid: user.id,
    name:
        user.userMetadata?['name']?.toString() ??
        user.email ??
        'Smart Pantry User',
    email: user.email ?? '',
    role: 'Household Admin',
    photoUrl: user.userMetadata?['avatar_url']?.toString() ?? '',
    isVerified: user.emailConfirmedAt != null,
  );
});

final darkModeProvider = NotifierProvider<ValueController<bool>, bool>(
  () => ValueController(false),
);

// ============================================================================
// UI STATE PROVIDERS
// ============================================================================

final selectedIndexProvider = NotifierProvider<ValueController<int>, int>(
  () => ValueController(0),
);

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

// ============================================================================
// AI / BUDGET PROVIDERS
// ============================================================================

final budgetPlanProvider =
    NotifierProvider<ValueController<List<String>>, List<String>>(
      () => ValueController(const [
        'Reuse pantry stock before reordering.',
        'Prioritize rice, eggs, vegetables, and cooking oil.',
        'Delay non-essential snacks until next week.',
      ]),
    );

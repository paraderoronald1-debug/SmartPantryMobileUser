import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_theme.dart';
import 'core/env_config.dart';
import 'providers/app_providers.dart';
import 'screens/auth_screen.dart';
import 'screens/shell_screen.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await EnvConfig.initialize();

  await Supabase.initialize(
    url: EnvConfig.supabaseUrl,
    anonKey: EnvConfig.supabaseAnonKey,
  );

  final settingsService = SettingsService();
  await settingsService.init();

  runApp(
    ProviderScope(
      overrides: [
        settingsServiceProvider.overrideWith((ref) => settingsService),

        darkModeProvider.overrideWith(
          () => ValueController(settingsService.getDarkMode()),
        ),

        currencyProvider.overrideWith(
          () => ValueController(settingsService.getCurrency()),
        ),

        expirationNotificationsProvider.overrideWith(
          () => ValueController(settingsService.getExpirationNotifications()),
        ),

        stockNotificationsProvider.overrideWith(
          () => ValueController(settingsService.getStockNotifications()),
        ),

        budgetNotificationsProvider.overrideWith(
          () => ValueController(settingsService.getBudgetNotifications()),
        ),
      ],
      child: const SmartPantryApp(),
    ),
  );
}

class SmartPantryApp extends ConsumerWidget {
  const SmartPantryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkMode = ref.watch(darkModeProvider);
    final loggedIn = ref.watch(sessionProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Pantry',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      home: loggedIn ? const ShellScreen() : const AuthScreen(),
    );
  }
}

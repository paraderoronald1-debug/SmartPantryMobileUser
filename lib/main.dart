import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_theme.dart';
import 'core/env_config.dart';
import 'providers/app_providers.dart';
import 'screens/auth_screen.dart';
import 'screens/shell_screen.dart';
import 'services/auth_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    FlutterError.reportError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'platform_dispatcher',
      ),
    );
    return true;
  };

  ErrorWidget.builder = (details) {
    return Material(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Something went wrong. Please restart Smart Pantry.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  };

  try {
    await EnvConfig.initialize();

    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
    );

    final authService = AuthService();
    await authService.enforceUserOnlyAccess();

    final settingsService = SettingsService();
    await settingsService.init();

    runApp(
      ProviderScope(
        overrides: [
          settingsServiceProvider.overrideWith((ref) => settingsService),
          darkModeProvider.overrideWith(
            () => ValueController(
              settingsService.getDarkMode(),
              onSet: settingsService.setDarkMode,
            ),
          ),
          currencyProvider.overrideWith(
            () => ValueController(
              settingsService.getCurrency(),
              onSet: settingsService.setCurrency,
            ),
          ),
          expirationNotificationsProvider.overrideWith(
            () => ValueController(
              settingsService.getExpirationNotifications(),
              onSet: settingsService.setExpirationNotifications,
            ),
          ),
          stockNotificationsProvider.overrideWith(
            () => ValueController(
              settingsService.getStockNotifications(),
              onSet: settingsService.setStockNotifications,
            ),
          ),
          budgetNotificationsProvider.overrideWith(
            () => ValueController(
              settingsService.getBudgetNotifications(),
              onSet: settingsService.setBudgetNotifications,
            ),
          ),
        ],
        child: const SmartPantryApp(),
      ),
    );
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'smart_pantry',
        context: ErrorDescription('during application startup'),
      ),
    );

    runApp(StartupFailureApp(message: error.toString()));
  }
}

class SmartPantryApp extends ConsumerWidget {
  const SmartPantryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkMode = ref.watch(darkModeProvider);
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Pantry',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        return child ?? const SizedBox.shrink();
      },
      home: authState.when(
        data: (value) {
          final loggedIn = value.session != null;
          return loggedIn ? const ShellScreen() : const AuthScreen();
        },
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (err, stk) =>
            Scaffold(body: Center(child: Text('Auth error: $err'))),
      ),
    );
  }
}

class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Pantry',
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Smart Pantry could not start.',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

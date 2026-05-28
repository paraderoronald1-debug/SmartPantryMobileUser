import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pantry/models/app_user.dart';
import 'package:smart_pantry/models/notification_model.dart';
import 'package:smart_pantry/models/pantry_item.dart';
import 'package:smart_pantry/providers/app_providers.dart';
import 'package:smart_pantry/providers/notification_providers.dart';
import 'package:smart_pantry/providers/pantry_providers.dart';
import 'package:smart_pantry/screens/auth_screen.dart';
import 'package:smart_pantry/screens/shell_screen.dart';

void main() {
  testWidgets('Shows AuthScreen when not authenticated', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AuthScreen())),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Shows ShellScreen when authenticated', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            const AppUser(
              uid: 'u1',
              name: 'Test',
              email: 'test@example.com',
              role: 'tester',
            ),
          ),
          pantryItemsProvider.overrideWithValue(
            const AsyncData(<PantryItem>[]),
          ),
          notificationsProvider.overrideWithValue(
            const AsyncData(<PantryNotification>[]),
          ),
        ],
        child: const MaterialApp(home: ShellScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
  });
}

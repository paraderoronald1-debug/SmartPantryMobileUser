import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pantry/models/app_user.dart';
import 'package:smart_pantry/models/household.dart';
import 'package:smart_pantry/providers/app_providers.dart';
import 'package:smart_pantry/screens/settings_screen.dart';

void main() {
  testWidgets(
    'Settings screen shows household name when joined',
    (tester) async {
      final user = AppUser(
        uid: 'user-1',
        name: 'Alice',
        email: 'alice@example.com',
        role: 'member',
      );

      final household = Household(
        id: 'house-1',
        householdName: 'Test Household',
        adminId: 'user-1',
        createdAt: DateTime(2024, 1, 1),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWithValue(user),
            currentHouseholdProvider.overrideWithValue(
              AsyncValue<Household?>.data(household),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SettingsScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Test Household'), findsOneWidget);
      expect(find.text('Household Admin Profile'), findsOneWidget);
    },
  );

  testWidgets(
    'Settings screen shows join prompt when no household',
    (tester) async {
      final user = AppUser(
        uid: 'user-1',
        name: 'Alice',
        email: 'alice@example.com',
        role: 'member',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWithValue(user),
            currentHouseholdProvider.overrideWithValue(
              const AsyncValue<Household?>.data(null),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SettingsScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No household joined yet.'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('Join Household'), findsWidgets);
    },
  );
}

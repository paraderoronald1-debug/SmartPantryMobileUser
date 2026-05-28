import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pantry/models/analytics_summary.dart';
import 'package:smart_pantry/models/app_user.dart';
import 'package:smart_pantry/models/household.dart';
import 'package:smart_pantry/models/pantry_item.dart';
import 'package:smart_pantry/providers/ai_providers.dart';
import 'package:smart_pantry/providers/analytics_providers.dart';
import 'package:smart_pantry/providers/app_providers.dart';
import 'package:smart_pantry/providers/notification_providers.dart';
import 'package:smart_pantry/providers/pantry_providers.dart';
import 'package:smart_pantry/screens/dashboard_screen.dart';

void main() {
  testWidgets(
    'Dashboard screen renders with household and analytics',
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

      final pantryItem = PantryItem(
        itemId: 'item-1',
        householdId: 'house-1',
        addedBy: 'user-1',
        itemName: 'Rice',
        category: 'Grains',
        quantity: 2.0,
        unit: 'kg',
        expirationDate: DateTime.now().add(
          const Duration(days: 5),
        ),
        price: 100.0,
        status: PantryStatus.expiringSoon,
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWithValue(user),
            currentHouseholdProvider.overrideWithValue(
              AsyncValue.data(household),
            ),
            pantryItemsProvider.overrideWithValue(
              AsyncValue.data([pantryItem]),
            ),
            analyticsProvider.overrideWithValue(
              const AsyncValue.data(
                AnalyticsSummary.empty,
              ),
            ),
            notificationsProvider.overrideWithValue(
              const AsyncValue.data([]),
            ),
            aiInsightsProvider.overrideWithValue(
              const AsyncValue.data([]),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: DashboardScreen(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Predicted Monthly Spend'), findsOneWidget);
      expect(find.text('Waste Risk Score'), findsOneWidget);
      expect(find.text('Items Expiring This Week'), findsOneWidget);
      expect(find.text('Budget Saved'), findsOneWidget);
    },
  );
}

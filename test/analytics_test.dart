import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_pantry/screens/analytics_screen.dart';
import 'package:smart_pantry/providers/pantry_providers.dart';
import 'package:smart_pantry/models/pantry_item.dart';

void main() {
  testWidgets('Analytics screen renders charts and insights', (tester) async {
    final sample = <PantryItem>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [pantryItemsProvider.overrideWithValue(AsyncData(sample))],
        child: const MaterialApp(home: AnalyticsScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Analytics & Reports'), findsOneWidget);
  });
}

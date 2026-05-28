import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pantry/models/pantry_item.dart';
import 'package:smart_pantry/providers/pantry_providers.dart';

void main() {
  test('pantryItemsProvider simple override', () {
    final sample = [
      PantryItem(
        itemId: '1',
        householdId: 'h1',
        addedBy: 'u1',
        itemName: 'Eggs',
        category: 'Protein',
        quantity: 12.0,
        unit: 'pcs',
        price: 120.0,
        expirationDate: DateTime.now().add(
          const Duration(days: 7),
        ),
        status: PantryStatus.fresh,
        createdAt: DateTime.now(),
      ),
    ];

    final container = ProviderContainer(
      overrides: [
        pantryItemsProvider.overrideWithValue(
          AsyncData(sample),
        ),
      ],
    );

    addTearDown(container.dispose);

    final items = container.read(pantryItemsProvider).requireValue;

    expect(items.length, 1);
    expect(items.first.itemName, 'Eggs');
  });
}

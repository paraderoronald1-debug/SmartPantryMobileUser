import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pantry/models/pantry_item.dart';
import 'package:smart_pantry/providers/pantry_providers.dart';

void main() {
  test('pantryItemsProvider override works', () {
    final sample = [
      PantryItem(
        itemId: '1',
        householdId: 'h1',
        addedBy: 'u1',
        itemName: 'Rice',
        category: 'Grains',
        quantity: 2.0,
        unit: 'kg',
        price: 200.0,
        expirationDate: DateTime.now().add(
          const Duration(days: 30),
        ),
        status: PantryStatus.expiringSoon,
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
    expect(items.first.itemName, 'Rice');
  });
}

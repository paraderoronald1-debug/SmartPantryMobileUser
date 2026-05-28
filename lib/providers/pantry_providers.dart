import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pantry_item.dart';
import '../services/pantry_repository.dart';
import 'app_providers.dart';

final pantryRepositoryProvider = Provider<PantryRepository>((ref) {
  return PantryRepository(Supabase.instance.client);
});

final pantryItemsProvider = StreamProvider.autoDispose<List<PantryItem>>((ref) {
  final householdId = ref.watch(
    currentHouseholdProvider.select((value) => value.asData?.value?.id),
  );

  if (householdId == null || householdId.isEmpty) {
    return Stream.value(const <PantryItem>[]);
  }

  return ref
      .read(pantryRepositoryProvider)
      .watchItemsByHousehold(householdId)
      .distinct(_samePantryItems);
});

bool _samePantryItems(List<PantryItem> previous, List<PantryItem> next) {
  if (identical(previous, next)) {
    return true;
  }
  if (previous.length != next.length) {
    return false;
  }

  for (var index = 0; index < previous.length; index++) {
    final left = previous[index];
    final right = next[index];
    if (left.itemId != right.itemId ||
        left.name != right.name ||
        left.category != right.category ||
        left.quantity != right.quantity ||
        left.unit != right.unit ||
        left.price != right.price ||
        left.expirationDate != right.expirationDate ||
        left.status != right.status) {
      return false;
    }
  }

  return true;
}

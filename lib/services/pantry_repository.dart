import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pantry_item.dart';

class PantryRepository {
  PantryRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'pantry_items';

  Stream<List<PantryItem>> watchItemsByHousehold(String householdId) {
    if (householdId.isEmpty) {
      return Stream.value(const <PantryItem>[]);
    }

    return _client
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('household_id', householdId)
        .order('expiration_date', ascending: true)
        .map((rows) => _rowsToItems(rows));
  }

  Future<List<PantryItem>> fetchItemsByHousehold(String householdId) async {
    if (householdId.isEmpty) {
      return const <PantryItem>[];
    }

    final rows = await _client
        .from(_table)
        .select()
        .eq('household_id', householdId)
        .order('expiration_date');

    return _rowsToItems(rows);
  }

  Future<PantryItem> createItem({
    required String householdId,
    required String addedBy,
    required String name,
    required String category,
    required double quantity,
    required String unit,
    required DateTime expirationDate,
    required double price,
  }) async {
    final status = PantryItem.evaluateStatus(
      quantity: quantity,
      expirationDate: expirationDate,
    );

    final item = PantryItem(
      itemId: '',
      householdId: householdId,
      addedBy: addedBy,
      itemName: name,
      category: category,
      quantity: quantity,
      unit: unit,
      expirationDate: expirationDate,
      price: price,
      status: status,
      createdAt: DateTime.now(),
    );

    final row = await _client
        .from(_table)
        .insert(item.toSupabaseInsert())
        .select()
        .single();

    return PantryItem.fromMap(row);
  }

  Future<PantryItem> updateItem(PantryItem item) async {
    final refreshed = item.copyWith(
      status: PantryItem.evaluateStatus(
        quantity: item.quantity,
        expirationDate: item.expirationDate,
      ),
    );

    final row = await _client
        .from(_table)
        .update(refreshed.toSupabaseUpdate())
        .eq('id', refreshed.itemId)
        .eq('household_id', refreshed.householdId)
        .select()
        .single();

    return PantryItem.fromMap(row);
  }

  Future<void> deleteItem(PantryItem item) async {
    await _client
        .from(_table)
        .delete()
        .eq('id', item.itemId)
        .eq('household_id', item.householdId);
  }

  List<PantryItem> _rowsToItems(List<dynamic> rows) {
    return rows
        .whereType<Map<String, dynamic>>()
        .map(PantryItem.fromMap)
        .toList(growable: false);
  }
}

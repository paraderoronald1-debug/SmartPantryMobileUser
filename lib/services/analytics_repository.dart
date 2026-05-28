import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/analytics_summary.dart';
import '../models/pantry_item.dart';

class AnalyticsRepository {
  AnalyticsRepository(this._client);

  final SupabaseClient _client;

  static const _pantryTable = 'pantry_items';

  Stream<AnalyticsSummary> watchSummary(String householdId) {
    return watchPantryItems(householdId).map(AnalyticsSummary.fromPantryItems);
  }

  Stream<List<ChartPoint>> watchSpendingTrend(String householdId) {
    return watchPantryItems(householdId).map(_spendingTrend);
  }

  Stream<List<ChartPoint>> watchWasteDistribution(String householdId) {
    return watchPantryItems(householdId).map(_wasteDistribution);
  }

  Stream<List<ChartPoint>> watchConsumptionTrend(String householdId) {
    return watchPantryItems(householdId).map(_consumption);
  }

  Stream<List<ChartPoint>> watchSavingsTrend(String householdId) {
    return watchPantryItems(householdId).map(_savings);
  }

  Stream<List<PantryItem>> watchPantryItems(String householdId) {
    if (householdId.isEmpty) {
      return Stream.value(const <PantryItem>[]);
    }

    return _client
        .from(_pantryTable)
        .stream(primaryKey: ['id'])
        .eq('household_id', householdId)
        .order('expiration_date', ascending: true)
        .map((rows) {
          return (rows as List)
              .whereType<Map<String, dynamic>>()
              .map(PantryItem.fromMap)
              .toList(growable: false);
        });
  }
}

List<ChartPoint> _spendingTrend(List<PantryItem> items) {
  final totals = <String, double>{};

  for (final item in items) {
    final label = _monthLabel(item.createdAt);
    totals[label] = (totals[label] ?? 0) + item.price;
  }

  return totals.entries
      .map((entry) => ChartPoint(entry.key, entry.value))
      .toList(growable: false);
}

List<ChartPoint> _wasteDistribution(List<PantryItem> items) {
  final riskItems = items.where(
    (item) =>
        item.status == PantryStatus.expired ||
        item.status == PantryStatus.expiringSoon,
  );
  final totals = <String, double>{};

  for (final item in riskItems) {
    totals[item.category] = (totals[item.category] ?? 0) + item.price;
  }

  final totalRisk = totals.values.fold<double>(
    0,
    (total, value) => total + value,
  );
  if (totalRisk == 0) {
    return const <ChartPoint>[];
  }

  return totals.entries
      .map((entry) => ChartPoint(entry.key, (entry.value / totalRisk) * 100))
      .toList(growable: false);
}

List<ChartPoint> _consumption(List<PantryItem> items) {
  final totals = <String, double>{};

  for (final item in items) {
    totals[item.name] = (totals[item.name] ?? 0) + item.quantity;
  }

  final sorted = totals.entries.toList()
    ..sort((left, right) => right.value.compareTo(left.value));

  return sorted
      .take(8)
      .map((entry) => ChartPoint(entry.key, entry.value))
      .toList(growable: false);
}

List<ChartPoint> _savings(List<PantryItem> items) {
  final totals = <String, double>{};

  for (final item in items) {
    final label = _monthLabel(item.createdAt);
    final retainedValue = item.status == PantryStatus.expired
        ? -item.price
        : item.status == PantryStatus.expiringSoon
            ? item.price * .5
            : item.price;
    totals[label] = (totals[label] ?? 0) + retainedValue;
  }

  var runningTotal = 0.0;
  return totals.entries.map((entry) {
    runningTotal += entry.value;
    return ChartPoint(entry.key, runningTotal.clamp(0, double.infinity));
  }).toList(growable: false);
}

String _monthLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  return '${months[date.month - 1]} ${date.year}';
}

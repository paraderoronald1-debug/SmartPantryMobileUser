import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/grocery_budget.dart';
import '../models/grocery_expense.dart';
import 'supabase_select_utils.dart';

class BudgetRepository {
  BudgetRepository(this._client);

  final SupabaseClient _client;

  static const _budgetTable = 'grocery_budgets';
  static const _expenseTable = 'grocery_expenses';

  Stream<GroceryBudget?> watchMonthlyBudget(
    String householdId,
    int month,
    int year,
  ) {
    if (householdId.isEmpty) {
      return Stream.value(null);
    }

    return _client
        .from(_budgetTable)
        .stream(primaryKey: ['id'])
        .eq('household_id', householdId)
        .map((rows) {
          final budgets = (rows as List)
              .whereType<Map<String, dynamic>>()
              .where((b) =>
                  (b['month'] as int?) == month && (b['year'] as int?) == year)
              .toList();

          if (budgets.isEmpty) {
            return null;
          }

          return GroceryBudget.fromMap(budgets.first);
        });
  }

  Stream<List<GroceryExpense>> watchExpenses(String householdId) {
    if (householdId.isEmpty) {
      return Stream.value(const <GroceryExpense>[]);
    }

    return _client
        .from(_expenseTable)
        .stream(primaryKey: ['id'])
        .eq('household_id', householdId)
        .order('purchase_date', ascending: false)
        .limit(120)
        .map((rows) => _rowsToExpenses(rows));
  }

  Future<GroceryBudget?> fetchMonthlyBudget(
    String householdId,
    int month,
    int year,
  ) async {
    if (householdId.isEmpty) {
      return null;
    }

    final row = await _client
        .from(_budgetTable)
        .select()
        .eq('household_id', householdId)
        .eq('month', month)
        .eq('year', year)
        .limit(1)
        .maybeSingle();

    if (row is! Map<String, dynamic>) {
      return null;
    }

    return GroceryBudget.fromMap(row);
  }

  Future<List<GroceryExpense>> fetchExpenses(
    String householdId, {
    int limit = 120,
  }) async {
    if (householdId.isEmpty) {
      return const <GroceryExpense>[];
    }

    var query = _client
        .from(_expenseTable)
        .select()
        .eq('household_id', householdId)
        .order('purchase_date', ascending: false);

    if (limit > 0) {
      query = query.limit(limit);
    }

    final rows = await query;
    return _rowsToExpenses(rows);
  }

  Future<GroceryBudget> createBudget({
    required String householdId,
    required double monthlyBudget,
    required int month,
    required int year,
  }) async {
    final row = await _client
        .from(_budgetTable)
        .insert({
          'household_id': householdId,
          'monthly_budget': monthlyBudget,
          'current_spend': 0,
          'month': month,
          'year': year,
        })
        .select()
        .single();

    return GroceryBudget.fromMap(row);
  }

  Future<GroceryExpense> addExpense({
    required String householdId,
    required String addedBy,
    required String itemName,
    required String category,
    required double quantity,
    required String unit,
    required double price,
    required DateTime purchaseDate,
  }) async {
    final row = await _client
        .from(_expenseTable)
        .insert({
          'household_id': householdId,
          'added_by': addedBy,
          'item_name': itemName.trim(),
          'category': category,
          'quantity': quantity,
          'unit': unit.trim(),
          'price': price,
          'purchase_date': purchaseDate.toIso8601String(),
        })
        .select()
        .single();

    return GroceryExpense.fromMap(row);
  }

  Future<void> refreshBudgetSpend({
    required String householdId,
    required int month,
    required int year,
  }) async {
    final expenseRows = await _client
        .from(_expenseTable)
        .select(normalizeSelect('price'))
        .eq('household_id', householdId)
        .gte('purchase_date', _dateString(DateTime(year, month)))
        .lt('purchase_date', _dateString(DateTime(year, month + 1)));
    final totalSpend = (expenseRows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .fold<double>(
          0,
          (sum, row) => sum + (row['price'] as num? ?? 0).toDouble(),
        );

    await _client
        .from(_budgetTable)
        .update({'current_spend': totalSpend})
        .eq('household_id', householdId)
        .eq('month', month)
        .eq('year', year);
  }

  List<GroceryExpense> _rowsToExpenses(List<dynamic> rows) {
    return rows
        .whereType<Map<String, dynamic>>()
        .map(GroceryExpense.fromMap)
        .toList(growable: false);
  }

  String _dateString(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

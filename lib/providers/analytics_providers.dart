import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/analytics_summary.dart';
import '../models/grocery_budget.dart';
import '../models/grocery_expense.dart';
import '../models/pantry_item.dart';
import 'app_providers.dart';
import 'pantry_providers.dart';

final householdExpensesProvider =
    StreamProvider.autoDispose<List<GroceryExpense>>(
  (ref) {
    final householdId = ref.watch(
      currentHouseholdProvider.select((value) => value.asData?.value?.id),
    );

    if (householdId == null || householdId.isEmpty) {
      return Stream.value(const <GroceryExpense>[]);
    }
    return ref
        .read(budgetRepositoryProvider)
        .watchExpenses(householdId)
        .distinct(_sameExpenses);
  },
);

final monthlyBudgetProvider = StreamProvider.autoDispose<GroceryBudget?>((ref) {
  final householdId = ref.watch(
    currentHouseholdProvider.select((value) => value.asData?.value?.id),
  );
  final now = DateTime.now();

  if (householdId == null || householdId.isEmpty) {
    return Stream.value(null);
  }

  return ref
      .read(budgetRepositoryProvider)
      .watchMonthlyBudget(
        householdId,
        now.month,
        now.year,
      )
      .distinct(_sameBudgets);
});

final analyticsProvider = Provider<AsyncValue<AnalyticsSummary>>((ref) {
  final pantryAsync = ref.watch(pantryItemsProvider);
  final expensesAsync = ref.watch(householdExpensesProvider);
  final budgetAsync = ref.watch(monthlyBudgetProvider);

  if (pantryAsync.isLoading ||
      expensesAsync.isLoading ||
      budgetAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (pantryAsync.hasError) {
    return AsyncValue.error(
      pantryAsync.error!,
      pantryAsync.stackTrace ?? StackTrace.current,
    );
  }

  if (expensesAsync.hasError) {
    return AsyncValue.error(
      expensesAsync.error!,
      expensesAsync.stackTrace ?? StackTrace.current,
    );
  }

  if (budgetAsync.hasError) {
    return AsyncValue.error(
      budgetAsync.error!,
      budgetAsync.stackTrace ?? StackTrace.current,
    );
  }

  final budget = budgetAsync.maybeWhen(
    data: (value) => value,
    orElse: () => null,
  );

  return AsyncValue.data(
    AnalyticsSummary.fromHouseholdData(
      pantryItems: pantryAsync.value ?? const [],
      expenses: expensesAsync.value ?? const [],
      budget: budget,
    ),
  );
});

final reportsChartsProvider = Provider<AsyncValue<ReportsChartData>>((ref) {
  final pantryAsync = ref.watch(pantryItemsProvider);
  final expensesAsync = ref.watch(householdExpensesProvider);
  final budgetAsync = ref.watch(monthlyBudgetProvider);

  if (pantryAsync.isLoading ||
      expensesAsync.isLoading ||
      budgetAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (pantryAsync.hasError) {
    return AsyncValue.error(
      pantryAsync.error!,
      pantryAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (expensesAsync.hasError) {
    return AsyncValue.error(
      expensesAsync.error!,
      expensesAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (budgetAsync.hasError) {
    return AsyncValue.error(
      budgetAsync.error!,
      budgetAsync.stackTrace ?? StackTrace.current,
    );
  }

  final pantryItems = pantryAsync.value ?? const <PantryItem>[];
  final expenses = expensesAsync.value ?? const <GroceryExpense>[];
  final budget = budgetAsync.value;

  // Use late-binding to prevent recalculation on every build
  return AsyncValue.data(
    ReportsChartData(
      spendingTrend: _spendingTrendFromExpenses(expenses),
      wasteDistribution: _wasteDistribution(pantryItems),
      consumption: _consumption(pantryItems),
      savings: _savings(expenses, budget),
    ),
  );
});

final spendingTrendProvider = Provider<AsyncValue<List<ChartPoint>>>((ref) {
  return ref.watch(reportsChartsProvider).whenData((data) {
    return data.spendingTrend;
  });
});

final wasteDistributionProvider = Provider<AsyncValue<List<ChartPoint>>>((ref) {
  return ref.watch(reportsChartsProvider).whenData((data) {
    return data.wasteDistribution;
  });
});

final consumptionProvider = Provider<AsyncValue<List<ChartPoint>>>((ref) {
  return ref.watch(reportsChartsProvider).whenData((data) {
    return data.consumption;
  });
});

final savingsProvider = Provider<AsyncValue<List<ChartPoint>>>((ref) {
  return ref.watch(reportsChartsProvider).whenData((data) {
    return data.savings;
  });
});

class ReportsChartData {
  const ReportsChartData({
    required this.spendingTrend,
    required this.wasteDistribution,
    required this.consumption,
    required this.savings,
  });

  final List<ChartPoint> spendingTrend;
  final List<ChartPoint> wasteDistribution;
  final List<ChartPoint> consumption;
  final List<ChartPoint> savings;
}

List<ChartPoint> _spendingTrendFromExpenses(List<GroceryExpense> expenses) {
  final totals = <String, double>{};

  for (final expense in expenses) {
    final label = _monthLabel(expense.purchaseDate);
    totals[label] = (totals[label] ?? 0) + expense.price;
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

List<ChartPoint> _savings(List<GroceryExpense> items, GroceryBudget? budget) {
  if (budget != null) {
    final remaining = (budget.monthlyBudget - budget.currentSpend)
        .clamp(0, double.infinity) as double;
    return [
      ChartPoint('Remaining Budget', remaining),
      ChartPoint('Spent', budget.currentSpend),
    ];
  }

  final totals = <String, double>{};

  for (final expense in items) {
    final label = _monthLabel(expense.purchaseDate);
    totals[label] = (totals[label] ?? 0) + expense.price;
  }

  var runningTotal = 0.0;
  return totals.entries.map((entry) {
    runningTotal += entry.value;
    return ChartPoint(
        entry.key, runningTotal.clamp(0, double.infinity) as double);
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

bool _sameExpenses(List<GroceryExpense> previous, List<GroceryExpense> next) {
  if (identical(previous, next)) {
    return true;
  }
  if (previous.length != next.length) {
    return false;
  }

  for (var index = 0; index < previous.length; index++) {
    final left = previous[index];
    final right = next[index];
    if (left.id != right.id ||
        left.itemName != right.itemName ||
        left.category != right.category ||
        left.quantity != right.quantity ||
        left.unit != right.unit ||
        left.price != right.price ||
        left.purchaseDate != right.purchaseDate) {
      return false;
    }
  }

  return true;
}

bool _sameBudgets(GroceryBudget? previous, GroceryBudget? next) {
  if (identical(previous, next)) {
    return true;
  }
  if (previous == null || next == null) {
    return previous == next;
  }

  return previous.id == next.id &&
      previous.monthlyBudget == next.monthlyBudget &&
      previous.currentSpend == next.currentSpend &&
      previous.month == next.month &&
      previous.year == next.year;
}

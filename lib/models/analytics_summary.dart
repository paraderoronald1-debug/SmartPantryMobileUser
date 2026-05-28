import 'grocery_budget.dart';
import 'grocery_expense.dart';
import 'pantry_item.dart';

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.totalSpend,
    required this.wasteScore,
    required this.budgetSaved,
    required this.monthlyPrediction,
  });

  static const empty = AnalyticsSummary(
    totalSpend: 0,
    wasteScore: 0,
    budgetSaved: 0,
    monthlyPrediction: 0,
  );

  final double totalSpend;
  final int wasteScore;
  final double budgetSaved;
  final double monthlyPrediction;

  factory AnalyticsSummary.fromPantryItems(
    List<PantryItem> items, {
    DateTime? now,
  }) {
    if (items.isEmpty) {
      return empty;
    }

    final currentDate = now ?? DateTime.now();
    final currentMonthSpend = items
        .where(
          (item) =>
              item.createdAt.year == currentDate.year &&
              item.createdAt.month == currentDate.month,
        )
        .fold<double>(0, (total, item) => total + item.price);
    final totalSpend = items.fold<double>(
      0,
      (total, item) => total + item.price,
    );
    final expiredValue = items
        .where((item) => item.status == PantryStatus.expired)
        .fold<double>(0, (total, item) => total + item.price);
    final expiringValue = items
        .where((item) => item.status == PantryStatus.expiringSoon)
        .fold<double>(0, (total, item) => total + item.price);
    final lowStockCount =
        items.where((item) => item.status == PantryStatus.lowStock).length;
    final atRiskValue = expiredValue + (expiringValue * .5);
    final valueRisk = totalSpend == 0 ? 0 : (atRiskValue / totalSpend) * 100;
    final wasteScore = (valueRisk + (lowStockCount * 2)).clamp(0, 100).round();
    final daysInMonth = DateTime(
      currentDate.year,
      currentDate.month + 1,
      0,
    ).day;
    final monthlyPrediction = currentMonthSpend == 0
        ? totalSpend
        : (currentMonthSpend / currentDate.day) * daysInMonth;
    final usableValue = totalSpend - expiredValue - (expiringValue * .35);

    return AnalyticsSummary(
      totalSpend: totalSpend,
      wasteScore: wasteScore,
      budgetSaved: usableValue.clamp(0, double.infinity).toDouble(),
      monthlyPrediction: monthlyPrediction,
    );
  }

  factory AnalyticsSummary.fromHouseholdData({
    required List<PantryItem> pantryItems,
    required List<GroceryExpense> expenses,
    GroceryBudget? budget,
    DateTime? now,
  }) {
    final currentDate = now ?? DateTime.now();
    final totalSpend = expenses.fold<double>(
      0,
      (total, expense) => total + expense.price,
    );

    final expiredValue = pantryItems
        .where((item) => item.status == PantryStatus.expired)
        .fold<double>(0, (total, item) => total + item.price);
    final expiringValue = pantryItems
        .where((item) => item.status == PantryStatus.expiringSoon)
        .fold<double>(0, (total, item) => total + item.price);
    final lowStockCount = pantryItems
        .where((item) => item.status == PantryStatus.lowStock)
        .length;
    final atRiskValue = expiredValue + (expiringValue * .5);
    final valueRisk =
        totalSpend == 0 ? 0 : (atRiskValue / (totalSpend + 1)) * 100;
    final wasteScore = (valueRisk + (lowStockCount * 2)).clamp(0, 100).round();
    final currentMonthExpenses = expenses
        .where((expense) =>
            expense.purchaseDate.year == currentDate.year &&
            expense.purchaseDate.month == currentDate.month)
        .fold<double>(0, (total, expense) => total + expense.price);
    final daysInMonth = DateTime(
      currentDate.year,
      currentDate.month + 1,
      0,
    ).day;
    final monthlyPrediction = budget != null
        ? (budget.currentSpend / currentDate.day) * daysInMonth
        : currentMonthExpenses == 0
            ? totalSpend
            : (currentMonthExpenses / currentDate.day) * daysInMonth;
    final budgetSaved = budget != null
        ? (budget.monthlyBudget - budget.currentSpend)
            .clamp(0, double.infinity)
            .toDouble()
        : (totalSpend - expiredValue - (expiringValue * .35))
            .clamp(0, double.infinity)
            .toDouble();

    return AnalyticsSummary(
      totalSpend: totalSpend,
      wasteScore: wasteScore,
      budgetSaved: budgetSaved,
      monthlyPrediction: monthlyPrediction,
    );
  }
}

class ChartPoint {
  const ChartPoint(this.label, this.value);
  final String label;
  final double value;
}

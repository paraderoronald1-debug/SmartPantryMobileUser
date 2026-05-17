class AnalyticsSummary {
  const AnalyticsSummary({
    required this.totalSpend,
    required this.wasteScore,
    required this.budgetSaved,
    required this.monthlyPrediction,
  });

  final double totalSpend;
  final int wasteScore;
  final double budgetSaved;
  final double monthlyPrediction;
}

class ChartPoint {
  const ChartPoint(this.label, this.value);
  final String label;
  final double value;
}

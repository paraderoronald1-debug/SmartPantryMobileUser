import 'package:flutter/foundation.dart';

/// API model for Analytics Summary
@immutable
class AnalyticsSummaryApi {
  final String id;
  final String userId;
  final String periodMonth;
  final double totalSpend;
  final int wasteScore;
  final double budgetSaved;
  final double monthlyPrediction;
  final Map<String, dynamic> metrics;
  final String createdAt;
  final String updatedAt;

  const AnalyticsSummaryApi({
    required this.id,
    required this.userId,
    required this.periodMonth,
    required this.totalSpend,
    required this.wasteScore,
    required this.budgetSaved,
    required this.monthlyPrediction,
    required this.metrics,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from JSON response (backend API)
  factory AnalyticsSummaryApi.fromJson(Map<String, dynamic> json) {
    return AnalyticsSummaryApi(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      periodMonth: json['period_month'] as String,
      totalSpend: (json['total_spend'] as num).toDouble(),
      wasteScore: json['waste_score'] as int,
      budgetSaved: (json['budget_saved'] as num).toDouble(),
      monthlyPrediction: (json['monthly_prediction'] as num).toDouble(),
      metrics: json['metrics'] as Map<String, dynamic>? ?? {},
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String,
    );
  }
}

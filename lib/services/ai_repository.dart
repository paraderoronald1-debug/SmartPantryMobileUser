import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ai_insight.dart';
import '../models/pantry_item.dart';
import 'alert_repository.dart';
import 'groq_ai_service.dart';

class AiRepository {
  AiRepository(
    this._client,
    this._alertRepository, [
    GroqAiService? groqAiService,
  ]) : _groqAiService = groqAiService ?? GroqAiService();

  final SupabaseClient _client;
  final AlertRepository _alertRepository;
  final GroqAiService _groqAiService;

  static const _table = 'ai_insights';
  static const _expensesTable = 'grocery_expenses';
  static const _budgetsTable = 'grocery_budgets';
  static const _wasteTable = 'waste_reports';

  Future<String> _invokeGroq(String prompt) async {
    try {
      return await _groqAiService.generateInsights(prompt: prompt);
    } catch (error) {
      // Graceful failure: return empty response to trigger fallback parsing
      throw Exception('Groq AI generation failed: $error');
    }
  }

  Future<AiInsight> createInsight({
    required String householdId,
    required String insightType,
    required String title,
    required String description,
  }) async {
    final row = await _client
        .from(_table)
        .insert({
          'household_id': householdId,
          'insight_type': insightType,
          'title': title.trim(),
          'description': description.trim(),
        })
        .select()
        .single();

    return AiInsight.fromMap(row);
  }

  Future<AiInsight> generateHouseholdInsights(
    String householdId,
    List<PantryItem> pantryItems,
  ) async {
    if (householdId.isEmpty) {
      throw Exception('Household must be selected to generate AI insights.');
    }

    final pantrySummary = _buildPantrySummary(pantryItems);
    final groceryExpenses = await _fetchTableData(
      _expensesTable,
      householdId: householdId,
      limit: 15,
      orderBy: 'purchase_date',
    );
    final groceryBudgets = await _fetchTableData(
      _budgetsTable,
      householdId: householdId,
      limit: 5,
      orderBy: 'created_at',
    );
    final wasteReports = await _fetchTableData(
      _wasteTable,
      householdId: householdId,
      limit: 10,
      orderBy: 'created_at',
    );

    final prompt = _buildHouseholdPrompt(
      pantrySummary: pantrySummary,
      groceryExpenses: groceryExpenses,
      groceryBudgets: groceryBudgets,
      wasteReports: wasteReports,
    );

    String response;
    try {
      response = await _invokeGroq(prompt);

      print('========== GROQ RESPONSE ==========');
      print(response);
      print('===================================');
    } catch (error) {
      // Fallback: generate a default health score if Groq fails
      response = _buildDefaultHealthScoreJson();
    }

    final parsedSections = _extractInsightSections(response);

    print('========== PARSED AI SECTIONS ==========');

    print(parsedSections);

    print('========================================');

    final insightSections = parsedSections.entries
        .where(
          (entry) =>
              entry.key.trim().isNotEmpty && entry.value.trim().isNotEmpty,
        )
        .toList(growable: true);
    final hasHealthScore = parsedSections.keys.any(
      (key) => key.toLowerCase().contains('pantry health score'),
    );

    if (!hasHealthScore) {
      insightSections.insert(
        0,
        MapEntry(
          'Pantry Health Score',
          _buildHealthScoreDescription(
            pantryItems: pantryItems,
            groceryExpenses: groceryExpenses,
            groceryBudgets: groceryBudgets,
            wasteReports: wasteReports,
          ),
        ),
      );
    }

    List<AiInsight> insights = [];

    try {
      insights = await _createInsights(
        householdId: householdId,
        sections: insightSections,
      );

      print(
        'Inserted ${insights.length} AI insights.',
      );
    } catch (error) {
      print(
        'AI insight insert failed: $error',
      );
    }

    final firstInsight = insights.isNotEmpty
        ? insights.first
        : await createInsight(
            householdId: householdId,
            insightType: 'pantry_health_score',
            title: 'Pantry Health Score',
            description: _buildHealthScoreDescription(
              pantryItems: pantryItems,
              groceryExpenses: groceryExpenses,
              groceryBudgets: groceryBudgets,
              wasteReports: wasteReports,
            ),
          );

    // Run alert synchronization asynchronously without blocking UI
    _synchronizeHouseholdAlerts(
      householdId: householdId,
      pantryItems: pantryItems,
      groceryExpenses: groceryExpenses,
      groceryBudgets: groceryBudgets,
      wasteReports: wasteReports,
    ).ignore();

    return firstInsight;
  }

  Stream<List<AiInsight>> watchInsights(
    String householdId,
  ) async* {
    if (householdId.isEmpty) {
      yield const <AiInsight>[];
      return;
    }

    while (true) {
      try {
        final rows = await _client
            .from(_table)
            .select()
            .eq('household_id', householdId)
            .order(
              'created_at',
              ascending: false,
            )
            .limit(20);

        final insights = (rows as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(
              (row) => AiInsight.fromMap(row),
            )
            .toList(growable: false);

        yield insights;
      } catch (_) {
        yield const <AiInsight>[];
      }

      await Future.delayed(
        const Duration(seconds: 2),
      );
    }
  }

  Future<List<AiInsight>> _createInsights({
    required String householdId,
    required List<MapEntry<String, String>> sections,
  }) async {
    final cleanSections = sections
        .where(
          (section) =>
              section.key.trim().isNotEmpty && section.value.trim().isNotEmpty,
        )
        .toList(growable: false);
    if (cleanSections.isEmpty) {
      return const <AiInsight>[];
    }
    final insertRows = [
      for (final section in cleanSections)
        {
          'household_id': householdId,
          'insight_type': section.key.trim().toLowerCase().replaceAll(' ', '_'),
          'title': section.key.trim(),
          'description': section.value.length > 500
              ? section.value.substring(0, 500)
              : section.value,
        },
    ];

    print('========== INSERT ROWS ==========');
    print(insertRows);
    print('=================================');

    final rows = await _client.from(_table).insert(insertRows).select();

    print('========== INSERTED ==========');
    print(rows);
    print('==============================');

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(AiInsight.fromMap)
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> _fetchTableData(
    String table, {
    required String householdId,
    required int limit,
    String? orderBy,
  }) async {
    dynamic query =
        _client.from(table).select().eq('household_id', householdId);

    if (orderBy != null && orderBy.isNotEmpty) {
      query = query.order(orderBy, ascending: false);
    }
    if (limit > 0) {
      query = query.limit(limit);
    }

    final rows = await query;
    return (rows as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList(growable: false) ??
        const <Map<String, dynamic>>[];
  }

  String _buildHouseholdPrompt({
    required String pantrySummary,
    required List<Map<String, dynamic>> groceryExpenses,
    required List<Map<String, dynamic>> groceryBudgets,
    required List<Map<String, dynamic>> wasteReports,
  }) {
    final expenseSummary = groceryExpenses.map((expense) {
      final name = expense['item_name']?.toString() ?? 'expense';
      final category = expense['category']?.toString() ?? 'uncategorized';
      final amount = expense['price']?.toString() ?? '0';
      final date = expense['purchase_date']?.toString() ?? 'unknown date';
      return '- $name, $category, PHP $amount, purchased $date';
    }).join('\n');

    final budgetSummary = groceryBudgets.isEmpty
        ? 'No household budget records available.'
        : groceryBudgets.map((budget) {
            final month = budget['month']?.toString() ?? 'unknown';
            final year = budget['year']?.toString() ?? 'unknown';
            final monthlyBudget = budget['monthly_budget']?.toString() ?? '0';
            final currentSpend = budget['current_spend']?.toString() ?? '0';
            return '- $month/$year budget PHP $monthlyBudget, spent PHP $currentSpend';
          }).join('\n');

    final wasteSummary = wasteReports.map((waste) {
      final name = waste['item_name']?.toString() ??
          waste['item_name_snapshot']?.toString() ??
          waste['name']?.toString() ??
          'item';
      final reason = waste['reason']?.toString() ??
          waste['waste_reason']?.toString() ??
          'no reason provided';
      final value = waste['estimated_value']?.toString() ??
          waste['price']?.toString() ??
          waste['cost']?.toString();
      return value == null
          ? '- $name wasted because $reason'
          : '- $name wasted because $reason, estimated value PHP $value';
    }).join('\n');

    return '''You are a Smart Pantry AI assistant.

Analyze this household's real Supabase data and produce actionable recommendations based only on the details below.

Respond ONLY as a valid JSON object with string values. Respond with ONLY JSON, no other text.

Example JSON format:
{
  "spending_insights": "Your text here",
  "waste_reduction_tips": "Your text here",
  "consume_first_recommendations": "Your text here"
}

Include these keys when relevant:
- spending_insights
- waste_reduction_tips
- consume_first_recommendations
- budget_recommendations
- expiration_analysis
- low_stock_insights
- pantry_health_score
- grocery_recommendations

PANTRY ITEMS:
$pantrySummary

RECENT EXPENSES (up to 15 grocery_expenses records):
${expenseSummary.isEmpty ? 'No recent expenses recorded.' : expenseSummary}

RECENT WASTE REPORTS (up to 10 waste_reports records):
${wasteSummary.isEmpty ? 'No waste reports recorded.' : wasteSummary}

BUDGET SUMMARY (grocery_budgets):
$budgetSummary

Use the data to generate spending insights, waste reduction tips, consume-first recommendations, budget recommendations, expiration analysis, and low-stock insights.

Avoid generic suggestions. Mention actual expiring items, low-stock items, expenses, budgets, waste entries, and pantry categories where possible.

IMPORTANT: Respond ONLY with valid JSON object, no markdown, no code blocks, no additional text.''';
  }

  String _buildPantrySummary(List<PantryItem> items) {
    if (items.isEmpty) {
      return 'Household has no pantry items.';
    }

    final entries = items.take(25).map((item) {
      final expires = item.daysUntilExpiry < 0
          ? 'expired'
          : item.daysUntilExpiry == 0
              ? 'expires today'
              : 'expires in ${item.daysUntilExpiry} day${item.daysUntilExpiry == 1 ? '' : 's'}';
      return '- ${item.name}, ${item.quantity} ${item.unit}, '
          '${item.category}, $expires, price PHP ${item.price.toStringAsFixed(2)}';
    }).toList(growable: false);

    if (items.length > 25) {
      entries.add('- and ${items.length - 25} more pantry items');
    }

    return entries.join('\n');
  }

  String _buildDefaultHealthScoreJson() {
    return jsonEncode({
      'pantry_health_score':
          'Unable to generate AI insights at this time. Please try again later.',
    });
  }

  Future<void> _synchronizeHouseholdAlerts({
    required String householdId,
    required List<PantryItem> pantryItems,
    required List<Map<String, dynamic>> groceryExpenses,
    required List<Map<String, dynamic>> groceryBudgets,
    required List<Map<String, dynamic>> wasteReports,
  }) async {
    try {
      final expiring = pantryItems.where((item) =>
          item.status == PantryStatus.expiringSoon ||
          item.status == PantryStatus.expired);
      for (final item in expiring) {
        final title = item.status == PantryStatus.expired
            ? '${item.name} expired'
            : '${item.name} expires soon';
        final message = item.status == PantryStatus.expired
            ? 'Remove or replace this item before planning meals.'
            : 'Use this item within ${item.daysUntilExpiry} days to avoid waste.';

        await _alertRepository.createAlert(
          householdId: householdId,
          title: title,
          message: message,
          type: 'expiration',
        );
      }

      final lowStockItems =
          pantryItems.where((item) => item.status == PantryStatus.lowStock);
      for (final item in lowStockItems) {
        await _alertRepository.createAlert(
          householdId: householdId,
          title: '${item.name} is low stock',
          message:
              'Current quantity is ${item.quantity} ${item.unit}. Consider restocking soon.',
          type: 'low_stock',
        );
      }

      if (groceryBudgets.isNotEmpty) {
        final currentBudget = groceryBudgets.first;
        final monthlyBudget = double.tryParse(
                currentBudget['monthly_budget']?.toString() ?? '') ??
            0;
        final currentSpend =
            double.tryParse(currentBudget['current_spend']?.toString() ?? '') ??
                0;
        if (monthlyBudget > 0 && currentSpend >= monthlyBudget * 0.9) {
          await _alertRepository.createAlert(
            householdId: householdId,
            title: 'Budget is nearing its limit',
            message:
                'Household has spent PHP ${currentSpend.toStringAsFixed(2)} of PHP ${monthlyBudget.toStringAsFixed(2)} this month.',
            type: 'budget',
          );
        }
      }

      if (wasteReports.length >= 3) {
        await _alertRepository.createAlert(
          householdId: householdId,
          title: 'Repeated waste patterns detected',
          message:
              'Several waste reports were logged recently. Review expiring items and adjust purchases to reduce spoilage.',
          type: 'waste',
        );
      }
    } catch (error) {
      // Silently fail - alerts are not critical
    }
  }

  String _buildHealthScoreDescription({
    required List<PantryItem> pantryItems,
    required List<Map<String, dynamic>> groceryExpenses,
    required List<Map<String, dynamic>> groceryBudgets,
    required List<Map<String, dynamic>> wasteReports,
  }) {
    final score = _computeHealthScore(
      pantryItems: pantryItems,
      groceryExpenses: groceryExpenses,
      groceryBudgets: groceryBudgets,
      wasteReports: wasteReports,
    );
    final riskyItems = pantryItems
        .where((item) =>
            item.status == PantryStatus.expiringSoon ||
            item.status == PantryStatus.expired)
        .length;
    final lowStockCount = pantryItems
        .where((item) => item.status == PantryStatus.lowStock)
        .length;
    final budgetNotes = groceryBudgets.isNotEmpty
        ? 'The latest budget record shows PHP ${groceryBudgets.first['current_spend'] ?? '0'} spent.'
        : 'No budget record is available for this household yet.';
    final wasteNotes = wasteReports.isNotEmpty
        ? '${wasteReports.length} recent waste report(s) were included.'
        : 'No waste reports are recorded yet.';

    return 'Pantry health score is $score out of 100. $budgetNotes '
        '$wasteNotes '
        '${riskyItems > 0 ? '$riskyItems item(s) are expiring or expired. ' : ''}'
        '${lowStockCount > 0 ? '$lowStockCount item(s) are low stock. ' : ''}'
        'Use this score to keep the household stocked, reduce waste, and stay within budget.';
  }

  int _computeHealthScore({
    required List<PantryItem> pantryItems,
    required List<Map<String, dynamic>> groceryExpenses,
    required List<Map<String, dynamic>> groceryBudgets,
    required List<Map<String, dynamic>> wasteReports,
  }) {
    final totalValue =
        pantryItems.fold<double>(0, (sum, item) => sum + item.price);
    final expiredValue = pantryItems
        .where((item) => item.status == PantryStatus.expired)
        .fold<double>(0, (sum, item) => sum + item.price);
    final expiringValue = pantryItems
        .where((item) => item.status == PantryStatus.expiringSoon)
        .fold<double>(0, (sum, item) => sum + item.price);
    final lowStockCount = pantryItems
        .where((item) => item.status == PantryStatus.lowStock)
        .length;

    final riskValue =
        totalValue == 0 ? 0 : (expiredValue + expiringValue * .6) / totalValue;
    final budgetPenalty = groceryBudgets.isNotEmpty
        ? (double.tryParse(
                    groceryBudgets.first['current_spend']?.toString() ?? '') ??
                0) /
            (double.tryParse(
                    groceryBudgets.first['monthly_budget']?.toString() ?? '') ??
                1)
        : 0;
    final wastePenalty = _wasteReportPenalty(wasteReports.length);
    final spendingPenalty = groceryExpenses.length > 12 ? 3 : 0;

    final rawScore = 100 -
        ((riskValue * 50) +
            (lowStockCount * 4) +
            (budgetPenalty * 25) +
            wastePenalty +
            spendingPenalty);
    return rawScore.clamp(0, 100).round();
  }

  double _wasteReportPenalty(int wasteReportCount) => wasteReportCount > 12
      ? 12
      : wasteReportCount > 6
          ? 8
          : wasteReportCount > 3
              ? 4
              : 0;

  Map<String, String> _extractInsightSections(String response) {
    final trimmed = response.trim();
    if (trimmed.isEmpty) {
      return {'Quick Recommendation': 'No insights were generated.'};
    }

    // First try strict JSON parsing
    try {
      final parsed = jsonDecode(trimmed);
      if (parsed is Map<String, dynamic>) {
        return parsed.map(
          (key, value) => MapEntry(
            key.toString(),
            _stringifyInsightValue(value),
          ),
        );
      }
    } catch (_) {
      // Try with JSON cleanup for common formatting issues
      try {
        // Remove markdown code blocks if present
        String cleaned = trimmed;
        if (cleaned.startsWith('```')) {
          cleaned = cleaned.replaceFirst(RegExp(r'^```(?:json)?\n'), '');
          cleaned = cleaned.replaceFirst(RegExp(r'\n```$'), '');
        }
        final parsed = jsonDecode(cleaned);
        if (parsed is Map<String, dynamic>) {
          return parsed.map(
            (key, value) => MapEntry(
              key.toString(),
              _stringifyInsightValue(value),
            ),
          );
        }
      } catch (_) {
        // Fall through to text-based parsing
      }
    }

    // Fallback: parse sectioned text
    final sections = <String, String>{};
    final marker = RegExp(
      r'^(?:\d+\.|\-)?\s*(Pantry Health Score|Spending Insights|Waste Reduction Tips|Waste Reduction Advice|Consume First Recommendations|Budget Recommendations|Budget Optimization|Low Stock Insights|Low Stock Prediction|Expiration Analysis|Recipe Recommendations|Grocery Recommendations|Household Food Analytics|Alerts|Summary|Insight|Recommendation)\s*[:\-]?\s*',
      caseSensitive: false,
    );
    var currentTitle = 'Household Summary';
    final buffer = StringBuffer();

    for (final line in trimmed.split(RegExp(r'\r?\n'))) {
      final match = marker.firstMatch(line);
      if (match != null) {
        if (buffer.isNotEmpty) {
          sections[currentTitle] = buffer.toString().trim();
          buffer.clear();
        }
        currentTitle = match.group(1) ?? currentTitle;
        final remainder = line.substring(match.end).trim();
        if (remainder.isNotEmpty) {
          buffer.writeln(remainder);
        }
      } else {
        buffer.writeln(line);
      }
    }

    final finalContent = buffer.toString().trim();
    if (finalContent.isNotEmpty) {
      sections[currentTitle] = finalContent;
    }

    if (sections.isEmpty) {
      sections['Household Summary'] = trimmed;
    }

    return sections;
  }

  String _stringifyInsightValue(dynamic value) {
    if (value == null) {
      return '';
    }

    if (value is String) {
      return value;
    }

    if (value is num || value is bool) {
      return value.toString();
    }

    if (value is List) {
      return value.map(_stringifyInsightValue).where((text) {
        return text.trim().isNotEmpty;
      }).join('\n');
    }

    if (value is Map) {
      return value.entries.map((entry) {
        final label = entry.key.toString();
        final content = _stringifyInsightValue(entry.value);
        return content.trim().isEmpty ? label : '$label: $content';
      }).join('\n');
    }

    return value.toString();
  }

  String _normalizeInsightType(String title) {
    return title
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }
}

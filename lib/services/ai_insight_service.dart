import 'dart:math';

import '../models/pantry_item.dart';

class AiInsightService {
  static final _plans = [
    [
      'Reuse pantry stock before reordering.',
      'Prioritize rice, eggs, vegetables, and cooking oil.',
      'Delay non-essential snacks until next week.',
    ],
    [
      'Cook expiring dairy and greens in the next two meals.',
      'Buy smaller fruit portions for the next grocery cycle.',
      'Move low-stock staples to the essentials list only.',
    ],
    [
      'Set a weekly cap for snacks and beverages.',
      'Use older purchase dates first to reduce waste.',
      'Shift budget toward protein and long-shelf-life staples.',
    ],
  ];

  List<String> generatePlan(List<PantryItem> items) {
    final expiring = items.where((item) => item.daysUntilExpiry <= 7).length;
    final lowStock = items
        .where((item) => item.status == PantryStatus.lowStock)
        .length;
    final index =
        (expiring + lowStock + Random().nextInt(_plans.length)) % _plans.length;
    return _plans[index];
  }

  List<String> insights(List<PantryItem> items) {
    final expired = items
        .where((item) => item.status == PantryStatus.expired)
        .toList();
    final soon = items
        .where((item) => item.status == PantryStatus.expiringSoon)
        .toList();
    return [
      'Vegetables are frequently wasted. Buy smaller quantities or plan meals earlier.',
      if (soon.any((item) => item.category == 'Dairy'))
        'Milk expires faster than average this week.',
      'Your spending increased by 15% this month compared with the prior trend.',
      if (expired.isNotEmpty)
        '${expired.length} item needs immediate removal or consumption review.',
      'Buying in smaller quantities may reduce waste for fruit and leafy greens.',
    ];
  }

  Object? generateInsights(List<PantryItem> pantry) {
    return null;
  }
}

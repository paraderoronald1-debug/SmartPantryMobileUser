import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/analytics_summary.dart';
import '../services/mock_data.dart';

final analyticsProvider = Provider<AnalyticsSummary>((ref) {
  return MockData.analytics;
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/ai_insight_service.dart';

final aiInsightServiceProvider = Provider<AiInsightService>((ref) {
  return AiInsightService();
});

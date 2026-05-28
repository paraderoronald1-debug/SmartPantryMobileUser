import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ai_insight.dart';
import '../models/pantry_item.dart';
import 'app_providers.dart';

final aiInsightsProvider = StreamProvider.autoDispose<List<AiInsight>>(
  (ref) {
    final householdAsync = ref.watch(
      currentHouseholdProvider,
    );

    return householdAsync.when(
      data: (household) {
        if (household == null || household.id.isEmpty) {
          return Stream.value(
            const <AiInsight>[],
          );
        }

        return ref
            .read(
              aiRepositoryProvider,
            )
            .watchInsights(
              household.id,
            )
            .distinct(
              _sameInsights,
            );
      },
      loading: () => Stream.value(
        const <AiInsight>[],
      ),
      error: (_, __) => Stream.value(
        const <AiInsight>[],
      ),
    );
  },
);

final aiPlanRefreshProvider =
    AsyncNotifierProvider.autoDispose<AiPlanRefreshNotifier, void>(
  () => AiPlanRefreshNotifier(),
);

class AiPlanRefreshNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> refresh({
    required String householdId,
    required List<PantryItem> pantryItems,
  }) async {
    // Prevent duplicate refreshes
    if (state.isLoading) {
      return;
    }

    state = const AsyncValue.loading();

    try {
      await ref
          .read(
            aiRepositoryProvider,
          )
          .generateHouseholdInsights(
            householdId,
            pantryItems,
          );

      // Let realtime stream update naturally
      state = const AsyncValue.data(
        null,
      );
    } catch (error, stackTrace) {
      state = AsyncValue.error(
        error,
        stackTrace,
      );
    }
  }
}

bool _sameInsights(
  List<AiInsight> previous,
  List<AiInsight> next,
) {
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
        left.title != right.title ||
        left.description != right.description ||
        left.createdAt != right.createdAt) {
      return false;
    }
  }

  return true;
}

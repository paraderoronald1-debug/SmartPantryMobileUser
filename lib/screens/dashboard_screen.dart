import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/analytics_summary.dart';
import '../models/notification_model.dart';
import '../models/pantry_item.dart';
import '../providers/ai_providers.dart';
import '../providers/analytics_providers.dart';
import '../providers/app_providers.dart';
import '../providers/notification_providers.dart';
import '../providers/pantry_providers.dart';
import '../services/error_handler.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/section_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final pantryItemsAsync = ref.watch(pantryItemsProvider);
    final analyticsAsync = ref.watch(analyticsProvider);
    final notificationsAsync = ref.watch(notificationsProvider);

    final pantryItems = pantryItemsAsync.maybeWhen(
      data: (value) => value,
      orElse: () => const <PantryItem>[],
    );
    final analytics = analyticsAsync.maybeWhen(
      data: (value) => value,
      orElse: () => AnalyticsSummary.empty,
    );
    final notifications = notificationsAsync.maybeWhen(
      data: (value) => value,
      orElse: () => const <PantryNotification>[],
    );
    final household = ref
        .watch(currentHouseholdProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);
    final aiInsightsAsync = ref.watch(aiInsightsProvider);
    final aiRefreshState = ref.watch(aiPlanRefreshProvider);
    final aiRefreshing = aiRefreshState.isLoading;
    final planItems = aiInsightsAsync.when(
      data: (insights) {
        if (insights.isEmpty) {
          return const [
            'No AI insights yet. Refresh to generate recommendations.',
          ];
        }

        return insights
            .map((insight) => '${insight.title}: ${insight.description}')
            .toList(growable: false);
      },
      loading: () => const ['Loading AI insights...'],
      error: (error, _) => ['Unable to load AI insights.'],
    );
    final loadError = pantryItemsAsync.maybeWhen<Object?>(
      error: (error, _) => error,
      orElse: () => null,
    );

    if (household == null) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dashboard',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 18),
              const Expanded(
                child: EmptyState(
                  title: 'Join a household to continue',
                  message:
                      'Connect to a shared household to access pantry items, budgets, expenses, and AI insights.',
                  icon: Icons.group_off,
                ),
              ),
              FilledButton.icon(
                onPressed: () =>
                    ref.read(selectedIndexProvider.notifier).set(3),
                icon: const Icon(Icons.group_add),
                label: const Text('Join Household'),
              ),
            ],
          ),
        ),
      );
    }

    final userInitial = user.name.trim().isEmpty
        ? '?'
        : user.name.characters.first.toUpperCase();

    if (pantryItems.isEmpty && loadError != null) {
      return SafeArea(
        child: EmptyState(
          title: 'Unable to load pantry',
          message: loadError.toString(),
          icon: Icons.error_outline,
        ),
      );
    }

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          // Lightweight refresh - only refresh streams, don't invalidate expensive providers
          try {
            await Future.wait([
              ref.read(pantryItemsProvider.future),
              ref.read(householdExpensesProvider.future),
              ref.read(monthlyBudgetProvider.future),
            ]).timeout(const Duration(seconds: 10));
          } catch (error) {
            if (context.mounted) {
              ErrorHandler.showError(context, error);
            }
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dashboard',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Chip(
                        label: Text(user.role),
                        avatar: const Icon(
                          Icons.admin_panel_settings,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                Badge(
                  label: Text(
                    '${notifications.length}',
                  ),
                  child: IconButton.filledTonal(
                    onPressed: () async {
                      await ref.read(notificationServiceProvider).initialize();

                      if (context.mounted) {
                        _showNotifications(context, notifications);
                      }
                    },
                    icon: const Icon(Icons.notifications_outlined),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(child: Text(userInitial)),
              ],
            ),
            const SizedBox(height: 24),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;

                final crossAxisCount = width > 1100
                    ? 4
                    : width > 680
                        ? 2
                        : 1;

                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  childAspectRatio: width > 680 ? 2.25 : 2.9,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    DashboardCard(
                      title: 'Predicted Monthly Spend',
                      value: analytics.monthlyPrediction,
                      prefix: 'PHP ',
                      icon: Icons.account_balance_wallet,
                      color: const Color(0xFF2563EB),
                    ),
                    DashboardCard(
                      title: 'Waste Risk Score',
                      value: analytics.wasteScore.toDouble(),
                      suffix: ' / 100',
                      icon: Icons.warning_amber,
                      color: const Color(0xFFEF4444),
                    ),
                    DashboardCard(
                      title: 'Items Expiring This Week',
                      value: pantryItems
                          .where(
                            (item) =>
                                item.daysUntilExpiry <= 7 &&
                                item.daysUntilExpiry >= 0,
                          )
                          .length
                          .toDouble(),
                      icon: Icons.calendar_month,
                      color: const Color(0xFFF59E0B),
                    ),
                    DashboardCard(
                      title: 'Budget Saved',
                      value: analytics.budgetSaved,
                      prefix: 'PHP ',
                      icon: Icons.savings,
                      color: const Color(0xFF16A34A),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 920;
                final wasted = _topWasteRisks(pantryItems);

                final topWasted = SectionCard(
                  title: 'Top Waste Risks',
                  height: 320,
                  child: wasted.isEmpty
                      ? const EmptyState(
                          title: 'No waste risk',
                          message: 'No expired or expiring items right now.',
                          icon: Icons.eco_outlined,
                        )
                      : Column(
                          children: [
                            for (final item in wasted)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 18),
                                child: _WasteRow(
                                  name: item.name,
                                  percent: item.percent,
                                  color: item.color,
                                ),
                              ),
                          ],
                        ),
                );

                final plan = SectionCard(
                  title: 'Best Budget Plan',
                  height: 320,
                  action: FilledButton.icon(
                    onPressed: pantryItems.isEmpty || aiRefreshing
                        ? null
                        : () async {
                            try {
                              await ref
                                  .read(aiPlanRefreshProvider.notifier)
                                  .refresh(
                                    householdId: household.id,
                                    pantryItems: pantryItems,
                                  );
                              if (context.mounted) {
                                ErrorHandler.showMessage(
                                  context,
                                  'AI plan refreshed.',
                                );
                              }
                            } catch (error) {
                              if (context.mounted) {
                                ErrorHandler.showError(context, error);
                              }
                            }
                          },
                    icon: aiRefreshing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: const Text(
                      'Refresh AI Plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final text in planItems)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Color(0xFF16A34A),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  text,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );

                return wide
                    ? Row(
                        children: [
                          Expanded(child: topWasted),
                          const SizedBox(width: 18),
                          Expanded(child: plan),
                        ],
                      )
                    : Column(
                        children: [topWasted, const SizedBox(height: 18), plan],
                      );
              },
            ),
            const SizedBox(height: 18),
            SectionCard(
              title: 'Consume First',
              height: 230,
              child: Builder(
                builder: (context) {
                  final consumeFirst = pantryItems
                      .where(
                        (item) =>
                            item.status == PantryStatus.expiringSoon ||
                            item.status == PantryStatus.expired,
                      )
                      .toList(growable: false);

                  if (consumeFirst.isEmpty) {
                    return const EmptyState(
                      title: 'Nothing urgent',
                      message: 'No expired or expiring items right now.',
                      icon: Icons.check_circle_outline,
                    );
                  }

                  return ListView(
                    children: consumeFirst
                        .map(
                          (item) => ListTile(
                            leading: const Icon(Icons.restaurant),
                            title: Text(item.name),
                            subtitle: Text(
                              item.daysUntilExpiry < 0
                                  ? 'Expired'
                                  : 'Expires in ${item.daysUntilExpiry} days',
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotifications(
    BuildContext context,
    List<PantryNotification> notifications,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        if (notifications.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No notifications right now.'),
          );
        }

        return SafeArea(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final notification = notifications[index];

              return ListTile(
                leading: Icon(
                  notification.isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                ),
                title: Text(notification.title),
                subtitle: Text(notification.message),
              );
            },
          ),
        );
      },
    );
  }

  List<({String name, double percent, Color color})> _topWasteRisks(
    List<PantryItem> items,
  ) {
    final riskItems = items
        .where(
          (item) =>
              item.status == PantryStatus.expired ||
              item.status == PantryStatus.expiringSoon,
        )
        .toList()
      ..sort((left, right) => right.price.compareTo(left.price));

    if (riskItems.isEmpty) {
      return const [];
    }

    final maxPrice = riskItems.first.price <= 0 ? 1 : riskItems.first.price;
    final colors = [
      const Color(0xFFEF4444),
      const Color(0xFFF59E0B),
      const Color(0xFF2563EB),
    ];

    return [
      for (var index = 0; index < riskItems.take(3).length; index++)
        (
          name: riskItems[index].name,
          percent: (riskItems[index].price / maxPrice).clamp(0, 1).toDouble(),
          color: colors[index % colors.length],
        ),
    ];
  }
}

class _WasteRow extends StatelessWidget {
  const _WasteRow({
    required this.name,
    required this.percent,
    required this.color,
  });

  final String name;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Text('${(percent * 100).round()}%'),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: percent,
          minHeight: 10,
          borderRadius: BorderRadius.circular(99),
          color: color,
          backgroundColor: color.withValues(alpha: .12),
        ),
      ],
    );
  }
}

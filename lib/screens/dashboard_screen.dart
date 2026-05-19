import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_model.dart';
import '../models/pantry_item.dart';
import '../providers/analytics_providers.dart';
import '../providers/app_providers.dart';
import '../providers/notification_providers.dart';
import '../providers/pantry_providers.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/section_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    final pantryItems = ref.watch(pantryItemsProvider);

    final analytics = ref.watch(analyticsProvider);

    final notifications = ref.watch(notificationsProvider);

    final generatedAlerts = ref
        .watch(notificationServiceProvider)
        .expirationAlerts(pantryItems);

    final userInitial = user.name.trim().isEmpty
        ? '?'
        : user.name.characters.first.toUpperCase();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pantryItemsProvider);

          ref.invalidate(analyticsProvider);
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
                        style: Theme.of(context).textTheme.headlineMedium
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
                  label: Text('${notifications.length}'),
                  child: IconButton.filledTonal(
                    onPressed: () async {
                      await ref.read(notificationServiceProvider).initialize();

                      if (context.mounted) {
                        _showNotifications(
                          context,
                          notifications,
                          generatedAlerts,
                        );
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

                final wasted = [
                  (name: 'Milk', percent: 0.68, color: const Color(0xFF2563EB)),
                  (
                    name: 'Banana',
                    percent: 0.54,
                    color: const Color(0xFFF59E0B),
                  ),
                  (
                    name: 'Leafy Greens',
                    percent: 0.79,
                    color: const Color(0xFF16A34A),
                  ),
                ];

                final topWasted = SectionCard(
                  title: 'Top Wasted Items',
                  height: 320,
                  child: Column(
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
                    onPressed: () {
                      ref.read(budgetPlanProvider.notifier).set([
                        'Buy only what you need this week.',
                        'Prioritize expiring items first.',
                        'Reduce duplicate pantry purchases.',
                      ]);
                    },
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate New Plan'),
                  ),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final text in ref.watch(budgetPlanProvider))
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
                              Expanded(child: Text(text)),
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
              child: ListView(
                children: pantryItems
                    .where(
                      (item) =>
                          item.status == PantryStatus.expiringSoon ||
                          item.status == PantryStatus.expired,
                    )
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
    List<String> generatedAlerts,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        if (notifications.isEmpty && generatedAlerts.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No notifications right now.'),
          );
        }

        return SafeArea(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length + generatedAlerts.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index >= notifications.length) {
                final alert = generatedAlerts[index - notifications.length];

                return ListTile(
                  leading: const Icon(Icons.warning_amber_outlined),
                  title: const Text('Pantry alert'),
                  subtitle: Text(alert),
                );
              }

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

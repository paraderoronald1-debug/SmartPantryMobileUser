import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_charts/charts.dart' hide ChartPoint;

import '../models/analytics_summary.dart';
import '../providers/ai_providers.dart';
import '../providers/analytics_providers.dart';
import '../providers/app_providers.dart';
import '../providers/pantry_providers.dart';
import '../services/error_handler.dart';
import '../widgets/empty_state.dart';
import '../widgets/section_card.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spending = ref.watch(spendingTrendProvider);
    final waste = ref.watch(wasteDistributionProvider);
    final consumption = ref.watch(consumptionProvider);
    final savings = ref.watch(savingsProvider);
    final aiInsightsAsync = ref.watch(aiInsightsProvider);
    final household = ref
        .watch(currentHouseholdProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);

    if (household == null) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Analytics & Reports',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 18),
              const Expanded(
                child: EmptyState(
                  title: 'Join a household to view analytics',
                  message:
                      'Connect to a shared household to unlock shared spending, waste, and pantry insights.',
                  icon: Icons.analytics_outlined,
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

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _refreshReports(context, ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Analytics & Reports',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 950;
                final charts = [
                  _ChartSection(
                    title: 'Monthly Spending Trend',
                    data: spending,
                    emptyMessage: 'Add purchased items to see spending.',
                    builder: (points) => _LineChart(data: points),
                  ),
                  _ChartSection(
                    title: 'Waste Distribution',
                    data: waste,
                    emptyMessage: 'No waste risk categories right now.',
                    builder: (points) => _WastePie(data: points),
                  ),
                  _ChartSection(
                    title: 'Pantry Consumption',
                    data: consumption,
                    emptyMessage: 'Add quantities to compare pantry stock.',
                    builder: (points) => _BarChart(data: points),
                  ),
                  _ChartSection(
                    title: 'Savings Overview',
                    data: savings,
                    emptyMessage:
                        'Savings appear after pantry items are added.',
                    builder: (points) => _AreaChart(data: points),
                  ),
                ];

                if (!wide) {
                  return Column(
                    children: charts
                        .map(
                          (chart) => Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: chart,
                          ),
                        )
                        .toList(),
                  );
                }

                return GridView.count(
                  crossAxisCount: 2,
                  childAspectRatio: 1.55,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: charts,
                );
              },
            ),
            const SizedBox(height: 18),
            Text(
              'Smart Insights',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            aiInsightsAsync.when(
              data: (data) {
                if (data.isEmpty) {
                  return const EmptyState(
                    title: 'No AI insights yet',
                    message:
                        'Generate insights from the dashboard to see recommendations here.',
                    icon: Icons.auto_awesome,
                  );
                }
                return _InsightsGrid(
                  data: data
                      .map(
                        (insight) => '${insight.title}: ${insight.description}',
                      )
                      .toList(growable: false),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => EmptyState(
                title: 'Unable to load insights',
                message: ErrorHandler.messageFor(error),
                icon: Icons.error_outline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refreshReports(BuildContext context, WidgetRef ref) async {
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
  }
}

class _ChartSection extends StatelessWidget {
  const _ChartSection({
    required this.title,
    required this.data,
    required this.emptyMessage,
    required this.builder,
  });

  final String title;
  final AsyncValue<List<ChartPoint>> data;
  final String emptyMessage;
  final Widget Function(List<ChartPoint> data) builder;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      height: 340,
      child: data.when(
        data: (points) {
          if (points.isEmpty) {
            return EmptyState(
              title: 'No data yet',
              message: emptyMessage,
              icon: Icons.bar_chart,
            );
          }

          return builder(points);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          title: 'Unable to load chart',
          message: ErrorHandler.messageFor(error),
          icon: Icons.error_outline,
        ),
      ),
    );
  }
}

class _InsightsGrid extends StatelessWidget {
  const _InsightsGrid({required this.data});

  final List<String> data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 900 ? 2 : 1;

        return GridView.count(
          crossAxisCount: columns,
          childAspectRatio: constraints.maxWidth > 900 ? 5 : 4,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: data
              .map(
                (text) => Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .05),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFF2563EB)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _LineChart extends StatelessWidget {
  const _LineChart({required this.data});

  final List<ChartPoint> data;

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      primaryXAxis: const CategoryAxis(
        labelIntersectAction: AxisLabelIntersectAction.trim,
        maximumLabelWidth: 80,
        labelRotation: 45,
      ),
      primaryYAxis: const NumericAxis(),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CartesianSeries<ChartPoint, String>>[
        LineSeries<ChartPoint, String>(
          dataSource: data,
          xValueMapper: (point, _) => _chartLabel(point.label, maxLength: 12),
          yValueMapper: (point, _) => point.value,
          color: const Color(0xFF2563EB),
          markerSettings: const MarkerSettings(isVisible: true),
        ),
      ],
    );
  }
}

class _AreaChart extends StatelessWidget {
  const _AreaChart({required this.data});

  final List<ChartPoint> data;

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      primaryXAxis: const CategoryAxis(
        labelIntersectAction: AxisLabelIntersectAction.trim,
        maximumLabelWidth: 80,
        labelRotation: 45,
      ),
      series: <CartesianSeries<ChartPoint, String>>[
        AreaSeries<ChartPoint, String>(
          dataSource: data,
          xValueMapper: (point, _) => _chartLabel(point.label, maxLength: 12),
          yValueMapper: (point, _) => point.value,
          color: const Color(0xFF16A34A).withValues(alpha: .28),
          borderColor: const Color(0xFF16A34A),
          borderWidth: 3,
        ),
      ],
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.data});

  final List<ChartPoint> data;

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      primaryXAxis: const CategoryAxis(
        labelIntersectAction: AxisLabelIntersectAction.trim,
        maximumLabelWidth: 80,
        labelRotation: 45,
      ),
      series: <CartesianSeries<ChartPoint, String>>[
        ColumnSeries<ChartPoint, String>(
          dataSource: data,
          xValueMapper: (point, _) => _chartLabel(point.label, maxLength: 12),
          yValueMapper: (point, _) => point.value,
          borderRadius: BorderRadius.circular(8),
          color: const Color(0xFF2563EB),
        ),
      ],
    );
  }
}

class _WastePie extends StatelessWidget {
  const _WastePie({required this.data});

  final List<ChartPoint> data;

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFFEF4444),
      const Color(0xFF2563EB),
      const Color(0xFFF59E0B),
      const Color(0xFF16A34A),
    ];

    return PieChart(
      PieChartData(
        centerSpaceRadius: 48,
        sections: [
          for (var i = 0; i < data.length; i++)
            PieChartSectionData(
              value: data[i].value,
              title: '${_chartLabel(data[i].label, maxLength: 8)}\n'
                  '${data[i].value.toStringAsFixed(1)}%',
              radius: 78,
              color: colors[i % colors.length],
              titleStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
  }
}

String _chartLabel(String label, {int maxLength = 14}) {
  final trimmed = label.trim();
  if (trimmed.length <= maxLength) {
    return trimmed;
  }

  final safeLength = maxLength < 4 ? maxLength : maxLength - 3;
  return '${trimmed.substring(0, safeLength)}...';
}

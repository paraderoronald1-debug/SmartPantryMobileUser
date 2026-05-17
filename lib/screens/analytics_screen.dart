import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_charts/charts.dart' hide ChartPoint;

import '../models/analytics_summary.dart';
import '../models/pantry_item.dart';
import '../providers/app_providers.dart';
import '../services/mock_data.dart';
import '../widgets/section_card.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPantry = ref.watch(pantryItemsProvider);
    final pantry = asyncPantry.value ?? const <PantryItem>[];
    final insights = ref.watch(aiInsightServiceProvider).insights(pantry);

    return SafeArea(
      child: ListView(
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
                SectionCard(
                  title: 'Monthly Spending Trend',
                  height: 340,
                  child: _LineChart(data: MockData.spendingTrend),
                ),
                SectionCard(
                  title: 'Waste Distribution',
                  height: 340,
                  child: _WastePie(data: MockData.wasteDistribution),
                ),
                SectionCard(
                  title: 'Pantry Consumption',
                  height: 340,
                  child: _BarChart(data: MockData.consumption),
                ),
                SectionCard(
                  title: 'Savings Overview',
                  height: 340,
                  child: _AreaChart(data: MockData.savings),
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
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900 ? 2 : 1;
              return GridView.count(
                crossAxisCount: columns,
                childAspectRatio: constraints.maxWidth > 900 ? 5 : 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: insights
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
                            const Icon(
                              Icons.auto_awesome,
                              color: Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                text,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LineChart extends StatelessWidget {
  const _LineChart({required this.data});
  final List<ChartPoint> data;

  @override
  Widget build(BuildContext context) {
    return SfCartesianChart(
      primaryXAxis: const CategoryAxis(),
      primaryYAxis: const NumericAxis(),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CartesianSeries<ChartPoint, String>>[
        LineSeries<ChartPoint, String>(
          dataSource: data,
          xValueMapper: (point, _) => point.label,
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
      primaryXAxis: const CategoryAxis(),
      series: <CartesianSeries<ChartPoint, String>>[
        AreaSeries<ChartPoint, String>(
          dataSource: data,
          xValueMapper: (point, _) => point.label,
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
      primaryXAxis: const CategoryAxis(),
      series: <CartesianSeries<ChartPoint, String>>[
        ColumnSeries<ChartPoint, String>(
          dataSource: data,
          xValueMapper: (point, _) => point.label,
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
              title: '${data[i].label}\n${data[i].value.round()}%',
              radius: 78,
              color: colors[i % colors.length],
              titleStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}

import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/views/widgets/panel.dart';

class TrendsChart extends ConsumerWidget {
  const TrendsChart({super.key});

  LineChartBarData _line(List<double> v, Color c) => LineChartBarData(
        spots: [for (var i = 0; i < v.length; i++) FlSpot(i.toDouble(), v[i])],
        isCurved: true,
        color: c,
        barWidth: 2,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: true, color: c.withOpacity(0.10)),
      );

  Widget _legend(String t, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(t, style: mono(size: 11, weight: FontWeight.w600)),
      ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trends = ref.watch(dashboardProvider.select((d) => d.trends));

    // Dynamic maxY based on actual telemetry
    final allValues = [...trends.critical, ...trends.high, ...trends.medium];
    final maxVal = allValues.fold<double>(5.0, (m, v) => v > m ? v : m);
    final maxY = max(10.0, (maxVal * 1.3).ceilToDouble());
    final interval = (maxY / 4).clamp(2.0, 500.0).toDouble();

    return Panel(
      title: 'Security Alert Trends',
      subtitle: 'Chronological telemetry distribution by severity',
      trailing: Wrap(spacing: 10, children: [
        _legend('Crit', AppColors.danger),
        _legend('High', AppColors.primary),
        _legend('Med', AppColors.info),
      ]),
      child: SizedBox(
        height: 210,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: 8,
            minY: 0,
            maxY: maxY,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: interval,
              getDrawingHorizontalLine: (_) => const FlLine(
                  color: AppColors.border, strokeWidth: 1, dashArray: [4, 4]),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: interval,
                  getTitlesWidget: (v, m) => SideTitleWidget(
                    axisSide: m.axisSide,
                    child: Text(v.toInt().toString(),
                        style: mono(size: 9, color: AppColors.textMuted)),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  interval: 2,
                  getTitlesWidget: (v, m) => SideTitleWidget(
                    axisSide: m.axisSide,
                    child: Text(trends.xLabels[v.toInt()] ?? '',
                        style: mono(size: 9, color: AppColors.textMuted)),
                  ),
                ),
              ),
            ),
            lineBarsData: [
              _line(trends.medium, AppColors.info),
              _line(trends.high, AppColors.primary),
              _line(trends.critical, AppColors.danger),
            ],
          ),
        ),
      ),
    );
  }
}

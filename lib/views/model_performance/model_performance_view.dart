import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/model_performance_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/model_metrics.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';

const _modelColors = [AppColors.info, AppColors.primary, AppColors.cyan, AppColors.purple];
String _pct(double v) => '${(v * 100).toStringAsFixed(1)}%';

class ModelPerformanceView extends ConsumerWidget {
  const ModelPerformanceView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cmp = ref.watch(modelPerformanceProvider);
    final models = cmp.models;
    final m = cmp.current;
    final bestF1 = cmp.bestF1;

    final comparison = SentinelCard(
      title: 'Model comparison (binary Normal / Attack)',
      child: ScrollTable(
        numeric: const {1, 2, 3, 4, 5},
        columns: const ['Model', 'Accuracy', 'Precision', 'Recall', 'F1', 'FP rate'],
        rows: [
          for (final x in models)
            [
              Text(x.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(_pct(x.accuracy), style: mono(size: 12)),
              Text(_pct(x.precision), style: mono(size: 12)),
              Text(_pct(x.recall), style: mono(size: 12)),
              Text(_pct(x.f1),
                  style: mono(
                      size: 12,
                      weight: FontWeight.w700,
                      color: x.f1 == bestF1 ? AppColors.success : AppColors.textPrimary)),
              Text(_pct(x.falsePositiveRate), style: mono(size: 12, color: AppColors.warning)),
            ],
        ],
      ),
    );

    final chart = SentinelCard(
      title: 'Metrics side by side',
      child: Column(children: [
        SizedBox(
          height: 230,
          child: BarChart(BarChartData(
            minY: 0,
            maxY: 1,
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: 0.25,
              getDrawingHorizontalLine: (_) => const FlLine(
                  color: AppColors.border, strokeWidth: 1, dashArray: [4, 4]),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 34,
                  interval: 0.25,
                  getTitlesWidget: (v, meta) => SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text('${(v * 100).toInt()}%',
                        style: mono(size: 9, color: AppColors.textMuted)),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (v, meta) => SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(ModelMetrics.headlineLabels[v.toInt()],
                        style: mono(size: 10, color: AppColors.textSecondary)),
                  ),
                ),
              ),
            ),
            barGroups: [
              for (var g = 0; g < ModelMetrics.headlineLabels.length; g++)
                BarChartGroupData(x: g, barsSpace: 3, barRods: [
                  for (var i = 0; i < models.length; i++)
                    BarChartRodData(
                      toY: models[i].headline[g],
                      width: 12,
                      color: _modelColors[i],
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                    ),
                ]),
            ],
          )),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 16, runSpacing: 6, children: [
          for (var i = 0; i < models.length; i++)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 9, height: 9, color: _modelColors[i]),
              const SizedBox(width: 6),
              Text(models[i].name, style: mono(size: 11)),
            ]),
        ]),
      ]),
    );

    final matrix = SentinelCard(
      title: 'Confusion matrix',
      trailing: DropdownButton<int>(
        value: cmp.selected,
        underline: const SizedBox.shrink(),
        items: [
          for (var i = 0; i < models.length; i++)
            DropdownMenuItem(value: i, child: Text(models[i].name, style: const TextStyle(fontSize: 13))),
        ],
        onChanged: (v) =>
            ref.read(modelPerformanceProvider.notifier).select(v ?? cmp.selected),
      ),
      child: Column(children: [
        Row(children: [
          const SizedBox(width: 72),
          Expanded(child: Center(child: Text('PRED NORMAL', style: mono(size: 10, color: AppColors.textSecondary)))),
          Expanded(child: Center(child: Text('PRED ATTACK', style: mono(size: 10, color: AppColors.textSecondary)))),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          SizedBox(width: 72, child: Text('ACTUAL\nNORMAL', style: mono(size: 10, color: AppColors.textSecondary))),
          Expanded(child: _cell('TN', m.tn, AppColors.success)),
          Expanded(child: _cell('FP', m.fp, AppColors.warning)),
        ]),
        Row(children: [
          SizedBox(width: 72, child: Text('ACTUAL\nATTACK', style: mono(size: 10, color: AppColors.textSecondary))),
          Expanded(child: _cell('FN', m.fn, AppColors.danger)),
          Expanded(child: _cell('TP', m.tp, AppColors.success)),
        ]),
        const SizedBox(height: 12),
        const Text(
            'FN = attacks that slipped through. FP = normal traffic flagged. '
            'Pick the model with both in mind, and check minority classes (R2L / U2R) in multiclass mode.',
            style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textSecondary)),
      ]),
    );

    return PageScaffold(
      title: 'Model Performance',
      subtitle: 'Compare trained classifiers on the held-out KDDTest+ evaluation.',
      children: [
        if (metricsArePlaceholders)
          const NoticeBar(
              'PLACEHOLDER METRICS. These numbers are illustrative so the screen can be demoed. '
              'Replace them in model_metrics.dart with the real results from your notebook (or load them from FastAPI) '
              'before the jury - announced results must match executed experiments.'),
        comparison,
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 900) {
            return Column(children: [chart, const SizedBox(height: 16), matrix]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 6, child: chart),
            const SizedBox(width: 16),
            Expanded(flex: 5, child: matrix),
          ]);
        }),
      ],
    );
  }
}

Widget _cell(String tag, int v, Color c) => Container(
      margin: const EdgeInsets.all(3),
      height: 84,
      decoration: BoxDecoration(
        color: c.withOpacity(0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withOpacity(0.4)),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('$v', style: mono(size: 18, weight: FontWeight.w700, color: c)),
        Text(tag, style: mono(size: 10, color: AppColors.textSecondary)),
      ]),
    );

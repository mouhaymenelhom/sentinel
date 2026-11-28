import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/model_performance_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/model_metrics.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

const _modelColors = [AppColors.cyan, AppColors.purple, AppColors.info, AppColors.success];
String _pct(double v) => '${(v * 100).toStringAsFixed(1)}%';

class ModelPerformanceView extends ConsumerWidget {
  const ModelPerformanceView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cmp = ref.watch(modelPerformanceProvider);
    final models = cmp.models;
    final m = cmp.current;
    final bestF1 = cmp.bestF1;

    return PageScaffold(
      title: 'AI Models & Benchmark Performance',
      subtitle:
          'Empirical evaluations of Model 1 (Logistic Regression) and Model 2 (Tree Ensemble) on NSL-KDD datasets.',
      children: [
        // Dataset context banner
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(LucideIcons.fileText, size: 20, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NSL-KDD BENCHMARK SPECIFICATION (Rapport_detaille_NSL-KDD_FR.docx)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Training Dataset: KDDTrain+ (125,973 samples) · Benchmark Test: KDDTest+ (22,544 samples: 9,711 Normal, 12,833 Attack) · Hard Zero-Day Test: KDDTest-21 (11,850 samples with removed difficulty-21 records).\n'
                      'Feature Preprocessing: 40 active NSL-KDD features (num_outbound_cmds excluded) -> 84 One-Hot columns + 37 StandardScaler numerical features = 121 preprocessed input dimensions.',
                      style: mono(size: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Comparison Table across all evaluated configurations
        SentinelCard(
          title: 'Model Comparison on KDDTest+ (22,544 Evaluation Samples)',
          child: ScrollTable(
            numeric: const {1, 2, 3, 4, 5, 6},
            columns: const [
              'Model Architecture',
              'Accuracy',
              'Precision',
              'Recall',
              'F1 Score',
              'FP Rate',
              'KDDTest-21 F1',
            ],
            rows: [
              for (final x in models)
                [
                  Text(x.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(_pct(x.accuracy), style: mono(size: 12)),
                  Text(_pct(x.precision), style: mono(size: 12)),
                  Text(_pct(x.recall), style: mono(size: 12)),
                  Text(
                    _pct(x.f1),
                    style: mono(
                      size: 12,
                      weight: FontWeight.w700,
                      color: x.f1 == bestF1 ? AppColors.success : AppColors.textPrimary,
                    ),
                  ),
                  Text(_pct(x.falsePositiveRate), style: mono(size: 12, color: AppColors.warning)),
                  Text(_pct(x.kddTest21F1), style: mono(size: 12, color: AppColors.cyan)),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Selected Model Deep-Dive Details
        SentinelCard(
          title: 'Selected Model Architecture & Parameters',
          trailing: DropdownButton<int>(
            value: cmp.selected,
            underline: const SizedBox.shrink(),
            items: [
              for (var i = 0; i < models.length; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text(models[i].name, style: const TextStyle(fontSize: 13)),
                ),
            ],
            onChanged: (v) {
              if (v != null) {
                ref.read(modelPerformanceProvider.notifier).select(v);
              }
            },
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _archParam('Architecture', m.architecture),
                        const SizedBox(height: 8),
                        _archParam('Hyperparameters', m.hyperparameters),
                        const SizedBox(height: 8),
                        _archParam('Input Dimensions', '${m.inputDimension} features (One-Hot + Scaled)'),
                        const SizedBox(height: 8),
                        _archParam('Technical Notes', m.notes),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Dataset Benchmark Comparison', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                          const Divider(height: 16, color: AppColors.border),
                          _benchmarkRow('Validation Acc (KDDTrain+)', _pct(m.validationAccuracy), AppColors.success),
                          _benchmarkRow('Validation F1 (KDDTrain+)', _pct(m.validationF1), AppColors.success),
                          _benchmarkRow('Test Acc (KDDTest+)', _pct(m.accuracy), AppColors.textPrimary),
                          _benchmarkRow('Test F1 (KDDTest+)', _pct(m.f1), AppColors.primary),
                          _benchmarkRow('Zero-Day Acc (KDDTest-21)', _pct(m.kddTest21Accuracy), AppColors.warning),
                          _benchmarkRow('Zero-Day F1 (KDDTest-21)', _pct(m.kddTest21F1), AppColors.cyan),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Visualizations Layout (Chart & Confusion Matrix)
        LayoutBuilder(builder: (context, c) {
          final chartWidget = SentinelCard(
            title: 'KDDTest+ Metrics Side-by-Side',
            child: Column(
              children: [
                SizedBox(
                  height: 220,
                  child: BarChart(BarChartData(
                    minY: 0,
                    maxY: 1,
                    alignment: BarChartAlignment.spaceAround,
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      horizontalInterval: 0.25,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppColors.border,
                        strokeWidth: 1,
                        dashArray: [4, 4],
                      ),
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
                            child: Text(
                              '${(v * 100).toInt()}%',
                              style: mono(size: 9, color: AppColors.textMuted),
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          getTitlesWidget: (v, meta) => SideTitleWidget(
                            axisSide: meta.axisSide,
                            child: Text(
                              ModelMetrics.headlineLabels[v.toInt()],
                              style: mono(size: 10, color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var g = 0; g < ModelMetrics.headlineLabels.length; g++)
                        BarChartGroupData(
                          x: g,
                          barsSpace: 4,
                          barRods: [
                            for (var i = 0; i < models.length; i++)
                              BarChartRodData(
                                toY: models[i].headline[g],
                                width: 11,
                                color: _modelColors[i],
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                              ),
                          ],
                        ),
                    ],
                  )),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < models.length; i++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 9, height: 9, color: _modelColors[i]),
                          const SizedBox(width: 6),
                          Text(models[i].name.split(':').first, style: mono(size: 11)),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          );

          final matrixWidget = SentinelCard(
            title: 'Confusion Matrix (KDDTest+: 22,544 samples)',
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 72),
                    Expanded(child: Center(child: Text('PRED NORMAL', style: mono(size: 10, color: AppColors.textSecondary)))),
                    Expanded(child: Center(child: Text('PRED ATTACK', style: mono(size: 10, color: AppColors.textSecondary)))),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    SizedBox(width: 72, child: Text('ACTUAL\nNORMAL', style: mono(size: 10, color: AppColors.textSecondary))),
                    Expanded(child: _matrixCell('TN', m.tn, AppColors.success)),
                    Expanded(child: _matrixCell('FP', m.fp, AppColors.warning)),
                  ],
                ),
                Row(
                  children: [
                    SizedBox(width: 72, child: Text('ACTUAL\nATTACK', style: mono(size: 10, color: AppColors.textSecondary))),
                    Expanded(child: _matrixCell('FN', m.fn, AppColors.danger)),
                    Expanded(child: _matrixCell('TP', m.tp, AppColors.success)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'FN (${m.fn}) = Attacks that slipped past detection · FP (${m.fp}) = Legitimate flows flagged.\n'
                  'Precision: ${_pct(m.precision)} · Recall: ${_pct(m.recall)} · Overall Accuracy: ${_pct(m.accuracy)}',
                  style: const TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.textSecondary),
                ),
              ],
            ),
          );

          if (c.maxWidth < 920) {
            return Column(children: [chartWidget, const SizedBox(height: 16), matrixWidget]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: chartWidget),
              const SizedBox(width: 16),
              Expanded(flex: 5, child: matrixWidget),
            ],
          );
        }),

        // Per-Class Breakdown Table if available
        if (m.classMetrics.isNotEmpty) ...[
          const SizedBox(height: 16),
          SentinelCard(
            title: '${m.name} — Per-Class Evaluation Breakdown',
            child: ScrollTable(
              numeric: const {1, 2, 3, 4},
              columns: const ['Attack Category', 'Precision', 'Recall', 'F1-Score', 'Support (Test Samples)'],
              rows: [
                for (final cm in m.classMetrics)
                  [
                    Text(cm.className, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: cm.className == 'Normal' ? AppColors.success : AppColors.textPrimary)),
                    Text(_pct(cm.precision), style: mono(size: 11.5)),
                    Text(_pct(cm.recall), style: mono(size: 11.5)),
                    Text(_pct(cm.f1Score), style: mono(size: 11.5, weight: FontWeight.w700, color: cm.f1Score > 0.7 ? AppColors.success : AppColors.warning)),
                    Text('${cm.support}', style: mono(size: 11.5, color: AppColors.textSecondary)),
                  ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _archParam(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: mono(size: 10, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _benchmarkRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: mono(size: 10.5, color: AppColors.textSecondary)),
          Text(value, style: mono(size: 11.5, weight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _matrixCell(String tag, int v, Color c) => Container(
        margin: const EdgeInsets.all(3),
        height: 76,
        decoration: BoxDecoration(
          color: c.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.withOpacity(0.4)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$v', style: mono(size: 17, weight: FontWeight.w700, color: c)),
            Text(tag, style: mono(size: 10, color: AppColors.textSecondary)),
          ],
        ),
      );
}

import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/analysis_controller.dart';
import 'package:sentinel/controllers/results_table_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/class_colors.dart';
import 'package:sentinel/models/analysis_state.dart';
import 'package:sentinel/views/widgets/kpi_card.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class NetworkAnalysisView extends ConsumerWidget {
  const NetworkAnalysisView({super.key});

  Future<void> _import(WidgetRef ref) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt'],
      withData: true,
    );
    final file = res?.files.single;
    if (file == null || file.bytes == null) return;
    await ref.read(analysisProvider.notifier).loadCsvBytes(file.name, file.bytes!);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(analysisProvider);
    final notifier = ref.read(analysisProvider.notifier);

    return PageScaffold(
      title: 'Network Analysis',
      subtitle: 'Import NSL-KDD records, classify them and review the results.',
      actions: [
        OutlinedButton.icon(
          onPressed: a.loading ? null : notifier.loadSample,
          icon: const Icon(Icons.science_outlined, size: 17),
          label: const Text('Load sample'),
        ),
        FilledButton.icon(
          onPressed: a.loading ? null : () => _import(ref),
          icon: const Icon(Icons.upload_file, size: 17),
          label: const Text('Import CSV'),
        ),
      ],
      children: [
        const NoticeBar(
            'Predictions come from a rule-based DEMO engine (PredictionService). '
            'Connect the trained model through FastAPI /predict before presenting real metrics.'),
        if (a.loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (a.error != null)
          SentinelCard(
            child: EmptyState(
              icon: LucideIcons.triangleAlert,
              title: 'Could not analyse the file',
              message: a.error!,
            ),
          )
        else if (!a.hasData)
          SentinelCard(
            child: EmptyState(
              icon: Icons.upload_file,
              title: 'No dataset loaded',
              message:
                  'Import a KDDTrain+/KDDTest+ style CSV (41 features + label) or load the generated sample.',
              action: FilledButton(
                  onPressed: notifier.loadSample, child: const Text('Load sample data')),
            ),
          )
        else
          _Results(state: a),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.state});
  final AnalysisState state;

  @override
  Widget build(BuildContext context) {
    final agree = state.labelAgreement;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
            'SOURCE: ${state.fileName}'
            '${agree == null ? '' : '   ·   BINARY AGREEMENT WITH FILE LABELS: ${(agree * 100).toStringAsFixed(1)}%'}',
            style: mono(size: 10.5, spacing: 0.8, color: AppColors.textMuted)),
      ),
      ResponsiveGrid(gap: 12, children: [
        KpiCard(
            label: 'Total connections',
            value: '${state.total}',
            icon: LucideIcons.activity,
            color: AppColors.info),
        KpiCard(
            label: 'Normal',
            value: '${state.normalCount}',
            icon: LucideIcons.circleCheck,
            color: AppColors.success),
        KpiCard(
            label: 'Attacks detected',
            value: '${state.attackCount}',
            icon: LucideIcons.triangleAlert,
            color: AppColors.danger),
        KpiCard(
            label: 'Attack rate',
            value: '${(state.attackRate * 100).toStringAsFixed(1)}%',
            icon: LucideIcons.shield,
            color: AppColors.primary),
      ]),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 960;
        final chart = _DistributionCard(counts: state.classCounts);
        const table = _ResultsCard();
        if (!wide) {
          return Column(children: [chart, const SizedBox(height: 16), table]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 340, child: chart),
          const SizedBox(width: 16),
          Expanded(child: table),
        ]);
      }),
    ]);
  }
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.counts});
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    return SentinelCard(
      title: 'Class distribution',
      child: Column(children: [
        SizedBox(
          height: 190,
          child: PieChart(PieChartData(
            sectionsSpace: 2,
            centerSpaceRadius: 54,
            startDegreeOffset: -90,
            sections: [
              for (final e in counts.entries.where((e) => e.value > 0))
                PieChartSectionData(
                    value: e.value.toDouble(),
                    color: classColor(e.key),
                    radius: 24,
                    showTitle: false),
            ],
          )),
        ),
        const SizedBox(height: 14),
        for (final e in counts.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                      color: classColor(e.key),
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 10),
              Expanded(child: Text(e.key, style: const TextStyle(fontSize: 13))),
              Text('${e.value}', style: mono(size: 12, weight: FontWeight.w700)),
              SizedBox(
                width: 52,
                child: Text(
                    total == 0 ? '' : '${(e.value / total * 100).toStringAsFixed(1)}%',
                    textAlign: TextAlign.right,
                    style: mono(size: 11, color: AppColors.textSecondary)),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _ResultsCard extends ConsumerWidget {
  const _ResultsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = ref.watch(resultsTableProvider);
    final page = ref.watch(resultsPageProvider);
    final controller = ref.read(resultsTableProvider.notifier);
    final visible = page.rows;

    return SentinelCard(
      title: 'Row-by-row results',
      trailing: TextButton.icon(
        onPressed: () async {
          await Clipboard.setData(
              ClipboardData(text: ref.read(analysisProvider.notifier).exportCsv()));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Results copied to clipboard as CSV'),
                behavior: SnackBarBehavior.floating));
          }
        },
        icon: const Icon(Icons.copy, size: 15),
        label: const Text('Copy CSV'),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final f in ResultFilter.values)
            ChoiceChip(
              label: Text(f.label),
              selected: table.filter == f,
              onSelected: (_) => controller.setFilter(f),
            ),
        ]),
        const SizedBox(height: 10),
        ScrollTable(
          numeric: const {0, 4, 5, 7},
          columns: const [
            '#', 'Proto', 'Service', 'Flag', 'Src bytes', 'Dst bytes',
            'Prediction', 'Conf.', 'File label'
          ],
          rows: [
            for (final r in visible)
              [
                Text('${r.id}', style: mono(size: 11.5, color: AppColors.textSecondary)),
                Text(r.protocol, style: mono(size: 11.5)),
                Text(r.service, style: mono(size: 11.5)),
                Text(r.flag, style: mono(size: 11.5)),
                Text('${r.srcBytes}', style: mono(size: 11.5)),
                Text('${r.dstBytes}', style: mono(size: 11.5)),
                StatusBadge(r.predicted, color: classColor(r.predicted)),
                Text('${(r.score * 100).toStringAsFixed(0)}%', style: mono(size: 11.5)),
                Text(r.actual ?? '—',
                    style: mono(
                        size: 11.5,
                        color: r.disagreesWithLabel
                            ? AppColors.warning
                            : AppColors.textSecondary)),
              ],
          ],
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text('Showing ${visible.length} of ${page.matching}',
              style: mono(size: 11, color: AppColors.textMuted)),
          const Spacer(),
          if (page.hasMore)
            TextButton(
                onPressed: controller.showMore,
                child: const Text('Show 50 more')),
        ]),
      ]),
    );
  }
}

import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/analysis_controller.dart';
import 'package:sentinel/controllers/results_table_controller.dart';
import 'package:sentinel/controllers/traffic_monitoring_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/class_colors.dart';
import 'package:sentinel/models/analysis_state.dart';
import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/views/widgets/flow_details_sheet.dart';
import 'package:sentinel/views/widgets/kpi_card.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class NetworkAnalysisView extends ConsumerStatefulWidget {
  const NetworkAnalysisView({super.key});

  @override
  ConsumerState<NetworkAnalysisView> createState() => _NetworkAnalysisViewState();
}

class _NetworkAnalysisViewState extends ConsumerState<NetworkAnalysisView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _importCsv(WidgetRef ref) async {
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
  Widget build(BuildContext context) {
    final monitoringState = ref.watch(trafficMonitoringProvider);
    final monitoringController = ref.read(trafficMonitoringProvider.notifier);
    final analysisState = ref.watch(analysisProvider);
    final analysisNotifier = ref.read(analysisProvider.notifier);

    return PageScaffold(
      title: 'Network Traffic Analysis',
      subtitle:
          'Live flow inspection, feature extraction, and multi-stage AI classification (Model 1 + Model 2).',
      actions: [
        FilledButton.icon(
          onPressed: monitoringController.toggleLive,
          icon: Icon(
            monitoringState.isLive ? LucideIcons.circleStop : LucideIcons.circlePlay,
            size: 16,
          ),
          label: Text(monitoringState.isLive ? 'Stop Live Capture' : 'Start Live Stream'),
          style: FilledButton.styleFrom(
            backgroundColor: monitoringState.isLive ? AppColors.danger : AppColors.success,
          ),
        ),
        OutlinedButton.icon(
          onPressed: () {
            ref.read(trafficCollectionServiceProvider).clearTraffic();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Flow buffer reset to baseline')),
            );
          },
          icon: const Icon(LucideIcons.refreshCw, size: 16),
          label: const Text('Reset Buffer'),
        ),
        OutlinedButton.icon(
          onPressed: analysisState.loading ? null : () => _importCsv(ref),
          icon: const Icon(LucideIcons.upload, size: 16),
          label: const Text('Import CSV'),
        ),
      ],
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: monitoringState.isLive ? AppColors.success : AppColors.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  monitoringState.isLive
                      ? 'LIVE TELEMETRY: Ingesting simulated network flows at 0.5 Hz · Preprocessing (121 features) · Evaluating dual AI models'
                      : 'BUFFER MODE: ${monitoringState.totalConnections} flows loaded · Ready for inspection and batch evaluation',
                  style: mono(size: 11.5, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),

        // Tabs
        TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(
              child: Row(
                children: [
                  const Icon(LucideIcons.activity, size: 16),
                  const SizedBox(width: 8),
                  Text('Live Flow Telemetry (${monitoringState.totalConnections})'),
                ],
              ),
            ),
            Tab(
              child: Row(
                children: [
                  const Icon(LucideIcons.fileSpreadsheet, size: 16),
                  const SizedBox(width: 8),
                  Text('Batch NSL-KDD Evaluation (${analysisState.total})'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Tab Content
        SizedBox(
          height: 820,
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Live Flow Telemetry
              _LiveFlowTelemetryTab(
                state: monitoringState,
                controller: monitoringController,
              ),

              // Tab 2: Batch CSV Ingestion
              _BatchCsvTab(
                state: analysisState,
                notifier: analysisNotifier,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LiveFlowTelemetryTab extends StatelessWidget {
  const _LiveFlowTelemetryTab({
    required this.state,
    required this.controller,
  });

  final TrafficMonitoringState state;
  final TrafficMonitoringController controller;

  @override
  Widget build(BuildContext context) {
    final filteredFlows = state.filteredFlows;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // KPI summary
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metricPill('Total Flows', '${state.totalConnections}', AppColors.info),
              _metricPill('Benign', '${state.benignCount}', AppColors.success),
              _metricPill('Suspicious', '${state.suspiciousCount}', AppColors.warning),
              _metricPill('Malicious', '${state.maliciousCount}', AppColors.danger),
              _metricPill('Model 1 Attacks', '${state.model1AttackDetections}', AppColors.cyan),
              _metricPill('Model 2 Attacks', '${state.model2AttackDetections}', AppColors.purple),
              _metricPill('Rule Hits', '${state.ruleTriggersCount}', AppColors.primary),
            ],
          ),
          const SizedBox(height: 16),

          // Filters and Search
          SentinelCard(
            title: 'Telemetry Filters & Sorting',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Search IP, port, protocol, service, attack type...',
                          prefixIcon: const Icon(LucideIcons.search, size: 16),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onChanged: controller.setSearchQuery,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        value: state.sortBy,
                        isDense: true,
                        decoration: InputDecoration(
                          labelText: 'Sort Telemetry',
                          labelStyle: mono(size: 11),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'timestamp_desc', child: Text('Newest First')),
                          DropdownMenuItem(value: 'timestamp_asc', child: Text('Oldest First')),
                          DropdownMenuItem(value: 'bytes_desc', child: Text('Highest Traffic Volume')),
                          DropdownMenuItem(value: 'confidence_desc', child: Text('Highest Confidence')),
                        ],
                        onChanged: (v) {
                          if (v != null) controller.setSortBy(v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Category:', style: mono(size: 11, color: AppColors.textMuted)),
                    for (final cat in ['All', 'Benign', 'Suspicious', 'Malicious', 'Unknown'])
                      ChoiceChip(
                        label: Text(cat, style: const TextStyle(fontSize: 12)),
                        selected: state.selectedCategoryFilter.toLowerCase() == cat.toLowerCase(),
                        onSelected: (selected) {
                          if (selected) controller.setCategoryFilter(cat);
                        },
                      ),
                    const SizedBox(width: 12),
                    Text('Severity:', style: mono(size: 11, color: AppColors.textMuted)),
                    for (final sev in ['All', 'Critical', 'High', 'Medium', 'Low'])
                      ChoiceChip(
                        label: Text(sev, style: const TextStyle(fontSize: 12)),
                        selected: state.selectedSeverityFilter.toLowerCase() == sev.toLowerCase(),
                        onSelected: (selected) {
                          if (selected) controller.setSeverityFilter(sev);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Flow Table
          SentinelCard(
            title: 'Monitored Traffic Flows (${filteredFlows.length} matching)',
            child: filteredFlows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'No flows match the active filter criteria.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ScrollTable(
                    numeric: const {0, 6, 8},
                    onTapRow: (index) {
                      showFlowDetailsSheet(context, filteredFlows[index]);
                    },
                    columns: const [
                      '# Flow',
                      'Time',
                      'Classification',
                      'Severity',
                      'Source Endpoint',
                      'Destination Endpoint',
                      'Volume',
                      'Detection Source',
                      'Conf.',
                    ],
                    rows: [
                      for (final flow in filteredFlows)
                        [
                          Text('#${flow.id}', style: mono(size: 11, color: AppColors.textSecondary)),
                          Text(
                            flow.timestamp.toIso8601String().substring(11, 19),
                            style: mono(size: 11),
                          ),
                          StatusBadge(flow.category.label, color: flow.category.color),
                          StatusBadge(flow.severity.label, color: flow.severity.color),
                          Text('${flow.sourceIp}:${flow.sourcePort}', style: mono(size: 11.5)),
                          Text('${flow.destinationIp}:${flow.destinationPort}', style: mono(size: 11.5)),
                          Text('${flow.totalBytes} B', style: mono(size: 11.5)),
                          Text(flow.detectionSource, style: mono(size: 11, color: AppColors.cyan)),
                          Text(
                            '${(flow.confidence * 100).toStringAsFixed(0)}%',
                            style: mono(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: flow.category.color,
                            ),
                          ),
                        ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _metricPill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text('$label: ', style: mono(size: 11, color: AppColors.textSecondary)),
          Text(value, style: mono(size: 12, weight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _BatchCsvTab extends StatelessWidget {
  const _BatchCsvTab({
    required this.state,
    required this.notifier,
  });

  final AnalysisState state;
  final AnalysisController notifier;

  @override
  Widget build(BuildContext context) {
    if (state.loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.error != null) {
      return SentinelCard(
        child: EmptyState(
          icon: LucideIcons.triangleAlert,
          title: 'Could not analyse the file',
          message: state.error!,
        ),
      );
    }

    if (!state.hasData) {
      return SentinelCard(
        child: EmptyState(
          icon: LucideIcons.uploadCloud,
          title: 'No CSV dataset evaluated yet',
          message: 'Import an NSL-KDD CSV file or run evaluation against the benchmark sample.',
          action: FilledButton(
            onPressed: notifier.loadSample,
            child: const Text('Evaluate NSL-KDD Benchmark Sample'),
          ),
        ),
      );
    }

    final agree = state.labelAgreement;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'SOURCE: ${state.fileName}'
              '${agree == null ? '' : '   ·   GROUND-TRUTH LABEL AGREEMENT: ${(agree * 100).toStringAsFixed(1)}%'}',
              style: mono(size: 11, spacing: 0.8, color: AppColors.textMuted),
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metricCard('Evaluated Rows', '${state.total}', LucideIcons.activity, AppColors.info),
              _metricCard('Normal Flows', '${state.normalCount}', LucideIcons.circleCheck, AppColors.success),
              _metricCard('Detected Attacks', '${state.attackCount}', LucideIcons.triangleAlert, AppColors.danger),
              _metricCard('Attack Ratio', '${(state.attackRate * 100).toStringAsFixed(1)}%', LucideIcons.shield, AppColors.primary),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 320,
                child: SentinelCard(
                  title: 'Multi-Class Attack Breakdown',
                  child: Column(
                    children: [
                      SizedBox(
                        height: 180,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 50,
                            startDegreeOffset: -90,
                            sections: [
                              for (final e in state.classCounts.entries.where((e) => e.value > 0))
                                PieChartSectionData(
                                  value: e.value.toDouble(),
                                  color: classColor(e.key),
                                  radius: 22,
                                  showTitle: false,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final e in state.classCounts.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: classColor(e.key),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12))),
                              Text('${e.value}', style: mono(size: 11, weight: FontWeight.w700)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SentinelCard(
                  title: 'NSL-KDD Ingested Records',
                  trailing: TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: notifier.exportCsv()));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Records exported to clipboard as CSV')),
                        );
                      }
                    },
                    icon: const Icon(LucideIcons.copy, size: 14),
                    label: const Text('Export CSV'),
                  ),
                  child: ScrollTable(
                    numeric: const {0, 4, 5, 7},
                    columns: const [
                      '#',
                      'Proto',
                      'Service',
                      'Flag',
                      'Src Bytes',
                      'Dst Bytes',
                      'Classification',
                      'Conf.',
                      'Actual Label',
                    ],
                    rows: [
                      for (final r in state.records.take(100))
                        [
                          Text('${r.id}', style: mono(size: 11, color: AppColors.textSecondary)),
                          Text(r.protocol, style: mono(size: 11)),
                          Text(r.service, style: mono(size: 11)),
                          Text(r.flag, style: mono(size: 11)),
                          Text('${r.srcBytes}', style: mono(size: 11)),
                          Text('${r.dstBytes}', style: mono(size: 11)),
                          StatusBadge(r.predicted, color: classColor(r.predicted)),
                          Text('${(r.score * 100).toStringAsFixed(0)}%', style: mono(size: 11)),
                          Text(
                            r.actual ?? '—',
                            style: mono(
                              size: 11,
                              color: r.disagreesWithLabel ? AppColors.warning : AppColors.textSecondary,
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricCard(String label, String value, IconData icon, Color color) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: mono(size: 10, color: AppColors.textSecondary)),
              Text(value, style: mono(size: 14, weight: FontWeight.w700, color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

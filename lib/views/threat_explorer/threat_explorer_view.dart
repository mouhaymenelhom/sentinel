import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/settings_controller.dart';
import 'package:sentinel/controllers/threat_explorer_controller.dart';
import 'package:sentinel/controllers/traffic_monitoring_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/class_colors.dart';
import 'package:sentinel/models/connection_record.dart';
import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/views/widgets/flow_details_sheet.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class ThreatExplorerView extends ConsumerStatefulWidget {
  const ThreatExplorerView({super.key});

  @override
  ConsumerState<ThreatExplorerView> createState() => _ThreatExplorerViewState();
}

class _ThreatExplorerViewState extends ConsumerState<ThreatExplorerView> {
  String _selectedSeverity = 'All';
  String _selectedSource = 'All';

  @override
  Widget build(BuildContext context) {
    final threshold = ref.watch(thresholdProvider);
    final filter = ref.watch(threatFilterProvider);
    final controller = ref.read(threatFilterProvider.notifier);
    final allThreatFlows = ref.watch(monitoredThreatFlowsProvider);

    // Apply severity and source filters
    final filteredFlows = allThreatFlows.where((f) {
      if (_selectedSeverity != 'All' &&
          f.severity.label.toLowerCase() != _selectedSeverity.toLowerCase()) {
        return false;
      }
      if (_selectedSource != 'All') {
        if (!f.detectionSource.toLowerCase().contains(_selectedSource.toLowerCase())) {
          return false;
        }
      }
      return true;
    }).toList();

    // Summary counts
    final criticalCount = allThreatFlows.where((f) => f.severity == ThreatSeverity.critical).length;
    final highCount = allThreatFlows.where((f) => f.severity == ThreatSeverity.high).length;
    final mediumCount = allThreatFlows.where((f) => f.severity == ThreatSeverity.medium).length;
    final lowCount = allThreatFlows.where((f) => f.severity == ThreatSeverity.low).length;

    return PageScaffold(
      title: 'Threat Detection & Explorer',
      subtitle:
          'Deep forensic inspection of detected network attacks, multi-model predictions, and explainable rationale.',
      actions: [
        FilledButton.icon(
          onPressed: () => context.go('/network-analysis'),
          icon: const Icon(LucideIcons.activity, size: 16),
          label: const Text('Live Network Analysis'),
        ),
      ],
      children: [
        // Summary KPI Bar
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _kpiTile('Active Threats', '${allThreatFlows.length}', LucideIcons.shieldAlert, AppColors.danger),
            _kpiTile('Critical', '$criticalCount', LucideIcons.flame, AppColors.danger),
            _kpiTile('High Severity', '$highCount', LucideIcons.triangleAlert, const Color(0xFFF97316)),
            _kpiTile('Medium', '$mediumCount', LucideIcons.alertCircle, AppColors.warning),
            _kpiTile('Low', '$lowCount', LucideIcons.info, AppColors.cyan),
          ],
        ),
        const SizedBox(height: 16),

        // Filter and Search Panel
        SentinelCard(
          title: 'Threat Categorization & Source Filters',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Attack Class chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Attack Vector:', style: mono(size: 11, color: AppColors.textMuted)),
                  for (final c in attackClasses)
                    FilterChip(
                      label: Text(c, style: const TextStyle(fontSize: 12)),
                      selected: filter.classes.contains(c),
                      selectedColor: classColor(c).withOpacity(0.25),
                      checkmarkColor: classColor(c),
                      onSelected: (on) => controller.toggleClass(c, on),
                    ),
                  const SizedBox(width: 8),
                  DropdownButton<String?>(
                    value: filter.protocol,
                    hint: const Text('Protocol', style: TextStyle(fontSize: 12)),
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem<String?>(value: null, child: Text('All protocols')),
                      DropdownMenuItem<String?>(value: 'tcp', child: Text('TCP')),
                      DropdownMenuItem<String?>(value: 'udp', child: Text('UDP')),
                      DropdownMenuItem<String?>(value: 'icmp', child: Text('ICMP')),
                    ],
                    onChanged: controller.setProtocol,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Severity & Source Filter Chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Severity:', style: mono(size: 11, color: AppColors.textMuted)),
                  for (final s in ['All', 'Critical', 'High', 'Medium', 'Low'])
                    ChoiceChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      selected: _selectedSeverity == s,
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedSeverity = s);
                      },
                    ),
                  const SizedBox(width: 12),
                  Text('Detection Source:', style: mono(size: 11, color: AppColors.textMuted)),
                  for (final src in ['All', 'Model 1', 'Model 2', 'Rule', 'Combined'])
                    ChoiceChip(
                      label: Text(src, style: const TextStyle(fontSize: 12)),
                      selected: _selectedSource == src,
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedSource = src);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Search box
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: TextField(
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search IP, destination, attack name, service...',
                    prefixIcon: const Icon(LucideIcons.search, size: 16),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onChanged: controller.setQuery,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Showing ${filteredFlows.length} threats · Min confidence ${(threshold * 100).toStringAsFixed(0)}% (configured in Settings)',
                style: mono(size: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Threats Table
        SentinelCard(
          title: 'Forensic Threat Records (${filteredFlows.length})',
          child: filteredFlows.isEmpty
              ? const EmptyState(
                  icon: LucideIcons.shieldCheck,
                  title: 'No threats match filter criteria',
                  message: 'Adjust severity, attack class, or confidence threshold in Settings.',
                )
              : ScrollTable(
                  numeric: const {0, 7},
                  onTapRow: (index) {
                    showFlowDetailsSheet(context, filteredFlows[index]);
                  },
                  columns: const [
                    '# ID',
                    'Time',
                    'Severity',
                    'Attack Class',
                    'Source Endpoint',
                    'Target Endpoint',
                    'Detection Source',
                    'Conf.',
                    'Explainable Rationale',
                  ],
                  rows: [
                    for (final flow in filteredFlows.take(filter.shown))
                      [
                        Text('#${flow.id}', style: mono(size: 11, color: AppColors.textSecondary)),
                        Text(
                          flow.timestamp.toIso8601String().substring(11, 19),
                          style: mono(size: 11),
                        ),
                        StatusBadge(flow.severity.label, color: flow.severity.color),
                        StatusBadge(flow.attackType, color: classColor(flow.attackType)),
                        Text('${flow.sourceIp}:${flow.sourcePort}', style: mono(size: 11.5)),
                        Text('${flow.destinationIp}:${flow.destinationPort}', style: mono(size: 11.5)),
                        Text(flow.detectionSource, style: mono(size: 11, color: AppColors.cyan)),
                        Text(
                          '${(flow.confidence * 100).toStringAsFixed(0)}%',
                          style: mono(
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: flow.category.color,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 260),
                          child: Text(
                            flow.explanation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _kpiTile(String label, String value, IconData icon, Color color) {
    return Container(
      width: 160,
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
              Text(label, style: mono(size: 10.5, color: AppColors.textSecondary)),
              Text(value, style: mono(size: 15, weight: FontWeight.w700, color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

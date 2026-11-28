import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/analysis_controller.dart';
import 'package:sentinel/controllers/settings_controller.dart';
import 'package:sentinel/controllers/threat_explorer_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/class_colors.dart';
import 'package:sentinel/models/connection_record.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class ThreatExplorerView extends ConsumerWidget {
  const ThreatExplorerView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasData = ref.watch(analysisProvider.select((a) => a.hasData));

    if (!hasData) {
      return PageScaffold(
        title: 'Threat Explorer',
        subtitle: 'Drill into every connection classified as an attack.',
        children: [
          SentinelCard(
            child: EmptyState(
              icon: LucideIcons.search,
              title: 'Nothing to explore yet',
              message: 'Run an analysis first, then come back to filter and inspect threats.',
              action: FilledButton(
                  onPressed: () => context.go('/network-analysis'),
                  child: const Text('Go to Network Analysis')),
            ),
          ),
        ],
      );
    }

    final threshold = ref.watch(thresholdProvider);
    final filter = ref.watch(threatFilterProvider);
    final results = ref.watch(threatResultsProvider);
    final controller = ref.read(threatFilterProvider.notifier);
    final hits = results.hits;
    final visible = results.visible;

    return PageScaffold(
      title: 'Threat Explorer',
      subtitle: 'Filter detected attacks and open any connection for details.',
      children: [
        SentinelCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final c in attackClasses)
                FilterChip(
                  label: Text(c),
                  selected: filter.classes.contains(c),
                  selectedColor: classColor(c).withOpacity(0.25),
                  checkmarkColor: classColor(c),
                  onSelected: (on) => controller.toggleClass(c, on),
                ),
              DropdownButton<String?>(
                value: filter.protocol,
                hint: const Text('Protocol'),
                underline: const SizedBox.shrink(),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('All protocols')),
                  for (final p in results.protocols) DropdownMenuItem<String?>(value: p, child: Text(p)),
                ],
                onChanged: controller.setProtocol,
              ),
            ]),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: TextField(
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Search id, service, flag, protocol…',
                  prefixIcon: Icon(LucideIcons.search, size: 16),
                  isDense: true,
                ),
                onChanged: controller.setQuery,
              ),
            ),
            const SizedBox(height: 10),
            Text(
                '${hits.length} threats  ·  min confidence ${(threshold * 100).toStringAsFixed(0)}% (change in Settings)',
                style: mono(size: 11, color: AppColors.textMuted)),
          ]),
        ),
        const SizedBox(height: 16),
        SentinelCard(
          title: 'Detected threats',
          child: hits.isEmpty
              ? const EmptyState(
                  icon: LucideIcons.shieldCheck,
                  title: 'No threats match',
                  message: 'Relax the filters or lower the confidence threshold.')
              : Column(children: [
                  ScrollTable(
                    numeric: const {0, 5},
                    onTapRow: (i) => _openDetails(context, visible[i]),
                    columns: const ['#', 'Class', 'Proto', 'Service', 'Flag', 'Conf.'],
                    rows: [
                      for (final r in visible)
                        [
                          Text('${r.id}', style: mono(size: 11.5, color: AppColors.info)),
                          StatusBadge(r.predicted, color: classColor(r.predicted)),
                          Text(r.protocol, style: mono(size: 11.5)),
                          Text(r.service, style: mono(size: 11.5)),
                          Text(r.flag, style: mono(size: 11.5)),
                          Text('${(r.score * 100).toStringAsFixed(0)}%',
                              style: mono(size: 11.5, weight: FontWeight.w700, color: classColor(r.predicted))),
                        ],
                    ],
                  ),
                  if (results.hasMore)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                          onPressed: controller.showMore,
                          child: const Text('Show 50 more')),
                    ),
                ]),
        ),
      ],
    );
  }
}

void _openDetails(BuildContext context, ConnectionRecord r) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Connection #${r.id}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(width: 12),
            StatusBadge(r.predicted, color: classColor(r.predicted)),
            const Spacer(),
            Text('${(r.score * 100).toStringAsFixed(0)}% conf.',
                style: mono(size: 12, color: AppColors.textSecondary)),
          ]),
          const SizedBox(height: 8),
          Text(classDescriptions[r.predicted] ?? '',
              style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            _chip('protocol', r.protocol),
            _chip('service', r.service),
            _chip('flag', r.flag),
            _chip('src_bytes', '${r.srcBytes}'),
            _chip('dst_bytes', '${r.dstBytes}'),
            for (final f in connectionDetailFeatures) _chip(f, r.feature(f)),
            if (r.actual != null) _chip('file label', r.actual!),
          ]),
        ]),
      ),
    ),
  );
}

Widget _chip(String k, String v) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text.rich(TextSpan(children: [
        TextSpan(text: '$k: ', style: mono(size: 11, color: AppColors.textSecondary)),
        TextSpan(text: v, style: mono(size: 11, weight: FontWeight.w700)),
      ])),
    );

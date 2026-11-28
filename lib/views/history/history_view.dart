import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/analysis_controller.dart';
import 'package:sentinel/controllers/history_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/class_colors.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

String _two(int n) => n.toString().padLeft(2, '0');
String fmtTime(DateTime d) =>
    '${d.year}-${_two(d.month)}-${_two(d.day)} ${_two(d.hour)}:${_two(d.minute)}:${_two(d.second)}';

class HistoryView extends ConsumerWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runs = ref.watch(historyProvider);
    final current = ref.watch(analysisProvider);

    return PageScaffold(
      title: 'Analysis History',
      subtitle: 'Every analysis run in this session, newest first.',
      actions: [
        OutlinedButton.icon(
          onPressed: current.hasData
              ? () async {
                  await Clipboard.setData(
                      ClipboardData(text: ref.read(analysisProvider.notifier).exportCsv()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Latest results copied as CSV'),
                        behavior: SnackBarBehavior.floating));
                  }
                }
              : null,
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Copy latest CSV'),
        ),
        OutlinedButton.icon(
          onPressed: runs.isEmpty ? null : ref.read(historyProvider.notifier).clear,
          icon: const Icon(Icons.delete_outline, size: 17),
          label: const Text('Clear'),
        ),
      ],
      children: [
        SentinelCard(
          child: runs.isEmpty
              ? EmptyState(
                  icon: LucideIcons.history,
                  title: 'No analyses yet',
                  message: 'Runs appear here as soon as you classify a dataset.',
                  action: FilledButton(
                      onPressed: () => context.go('/network-analysis'),
                      child: const Text('Run an analysis')),
                )
              : ScrollTable(
                  numeric: const {2, 3},
                  columns: const ['Time', 'Source', 'Total', 'Attacks', 'Breakdown'],
                  rows: [
                    for (final r in runs)
                      [
                        Text(fmtTime(r.at), style: mono(size: 11.5)),
                        Text(r.source, style: const TextStyle(fontSize: 13)),
                        Text('${r.total}', style: mono(size: 11.5)),
                        Text('${r.attacks}',
                            style: mono(size: 11.5, weight: FontWeight.w700, color: AppColors.danger)),
                        Wrap(spacing: 4, children: [
                          for (final e in r.byClass.entries.where((e) => e.value > 0))
                            StatusBadge('${e.key} ${e.value}', color: classColor(e.key), dot: false),
                        ]),
                      ],
                  ],
                ),
        ),
        const SizedBox(height: 10),
        Text('History is kept in memory only and resets when the app restarts.',
            style: mono(size: 10.5, color: AppColors.textMuted)),
      ],
    );
  }
}

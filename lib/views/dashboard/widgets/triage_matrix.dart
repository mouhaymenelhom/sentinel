import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/views/widgets/panel.dart';

class TriageMatrix extends ConsumerWidget {
  const TriageMatrix({super.key});

  static const _colors = <Color>[
    AppColors.primary,
    AppColors.primary,
    Color(0xFFB45309),
    AppColors.danger,
    AppColors.info,
  ];
  static const _full = ['New', 'Assigned', 'In Prog', 'Escalated', 'Resolved'];
  static const _short = ['New', 'Asgn', 'Prog', 'Esc', 'Done'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final triage = ref.watch(dashboardProvider.select((d) => d.triage));
    final rows = triage.rows;
    final colMax = triage.columnMax;

    return Panel(
      title: 'Alert Age & Triage Matrix',
      subtitle: 'Queue saturation across analyst response stages',
      trailing: Text('Updated 14s ago',
          style: mono(size: 10, color: AppColors.textSecondary)),
      child: LayoutBuilder(builder: (context, c) {
        final narrow = c.maxWidth < 420;
        final headers = narrow ? _short : _full;
        return Column(
          children: [
            Row(children: [
              Expanded(
                  flex: 13,
                  child: Text(narrow ? 'Age' : 'Age Bucket',
                      style: mono(size: 10, color: AppColors.textSecondary))),
              for (final h in headers)
                Expanded(
                  flex: 10,
                  child: Text(h,
                      textAlign: TextAlign.center,
                      style: mono(size: 10, color: AppColors.textSecondary)),
                ),
            ]),
            const SizedBox(height: 8),
            for (final r in rows)
              Row(children: [
                Expanded(
                  flex: 13,
                  child: Text(r.$1,
                      style: mono(size: narrow ? 10 : 11, color: AppColors.textSecondary)),
                ),
                for (var i = 0; i < 5; i++)
                  Expanded(
                    flex: 10,
                    child: _cell(r.$2[i], colMax[i], _colors[i]),
                  ),
              ]),
          ],
        );
      }),
    );
  }

  Widget _cell(int v, int max, Color base) {
    final t = v / max;
    return Container(
      margin: const EdgeInsets.all(1),
      height: 36,
      alignment: Alignment.center,
      color: base.withOpacity(0.10 + 0.50 * t),
      child: Text('$v',
          style: mono(
              size: 12,
              weight: t > 0.6 ? FontWeight.w700 : FontWeight.w500,
              color: t > 0.3 ? Colors.white : AppColors.textSecondary)),
    );
  }
}

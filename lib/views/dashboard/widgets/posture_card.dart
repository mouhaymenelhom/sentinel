import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/views/widgets/panel.dart';

class PostureCard extends ConsumerWidget {
  const PostureCard({super.key});

  Widget _legend(String label, String value, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Container(
              width: 8,
              height: 8,
              decoration:
                  BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Flexible(
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              TextSpan(
                  text: value,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: c)),
            ])),
          ),
        ]),
      );

  Widget _action(InlineSpan text, String btn, Color color, {bool filled = false}) =>
      Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          Expanded(child: Text.rich(text, style: const TextStyle(fontSize: 12.5))),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: filled ? color : color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(btn,
                style: mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: filled ? Colors.black : color)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posture = ref.watch(dashboardProvider.select((d) => d.posture));
    return Panel(
      title: 'Security Posture & AI Advice',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.info.withOpacity(0.15),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text('AI-GEN',
            style: mono(size: 9, weight: FontWeight.w700, color: AppColors.info)),
      ),
      child: Column(
        children: [
          Row(children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(alignment: Alignment.center, children: [
                PieChart(PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 38,
                  startDegreeOffset: -90,
                  sections: [
                    PieChartSectionData(
                        value: posture.hardenedPct.toDouble(), color: AppColors.info, radius: 9, showTitle: false),
                    PieChartSectionData(
                        value: posture.pendingPatchesPct.toDouble(), color: AppColors.primary, radius: 9, showTitle: false),
                    PieChartSectionData(
                        value: posture.exposedPortsPct.toDouble(), color: AppColors.danger, radius: 9, showTitle: false),
                  ],
                )),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${posture.score}', style: mono(size: 20, weight: FontWeight.w700)),
                  Text('/100', style: mono(size: 9, color: AppColors.textMuted)),
                ]),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _legend('Hardened Controls', '${posture.hardenedPct}%', AppColors.info),
                _legend('Pending Patches', '${posture.pendingPatchesPct}%', AppColors.primary),
                _legend('Exposed Ports', '${posture.exposedPortsPct}%', AppColors.danger),
              ]),
            ),
          ]),
          const SizedBox(height: 6),
          for (final a in posture.actions)
            _action(
              TextSpan(children: [
                TextSpan(text: a.prefix),
                if (a.highlight != null)
                  TextSpan(text: a.highlight, style: mono(size: 12, color: a.color)),
                if (a.suffix.isNotEmpty) TextSpan(text: a.suffix),
              ]),
              a.button,
              a.color,
              filled: a.filled,
            ),
        ],
      ),
    );
  }
}

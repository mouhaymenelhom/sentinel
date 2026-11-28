import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/views/dashboard/widgets/attack_vectors_card.dart';
import 'package:sentinel/views/dashboard/widgets/incidents_card.dart';
import 'package:sentinel/views/dashboard/widgets/kpi_tile.dart';
import 'package:sentinel/views/dashboard/widgets/modules_card.dart';
import 'package:sentinel/views/dashboard/widgets/posture_card.dart';
import 'package:sentinel/views/dashboard/widgets/trends_chart.dart';
import 'package:sentinel/views/dashboard/widgets/triage_matrix.dart';
import 'package:sentinel/views/widgets/adaptive_grid.dart';

class DashboardView extends ConsumerWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dashboardProvider);
    final phone = MediaQuery.sizeOf(context).width < 700;
    return SingleChildScrollView(
      padding: EdgeInsets.all(phone ? 12 : 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 1180;

        // Equal-height 3-column row on wide screens, stacked panels otherwise.
        Widget row(double height, List<(int, Widget)> items) {
          if (!wide) {
            return Column(children: [
              for (final it in items) ...[it.$2, const SizedBox(height: 12)],
            ]);
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: height,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(flex: items[i].$1, child: items[i].$2),
                ],
              ]),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('ILLUSTRATIVE MOCK DATA',
                  style: mono(size: 10, spacing: 1.2, color: AppColors.textMuted)),
            ),
            AdaptiveGrid(
              spanLastIfOdd: true,
              columnsFor: (w) => w >= 1150 ? 5 : (w >= 760 ? 3 : 2),
              children: [for (final k in data.kpis) KpiTile(metric: k)],
            ),
            const SizedBox(height: 12),
            row(330, const [
              (5, TrendsChart()),
              (6, TriageMatrix()),
              (4, PostureCard()),
            ]),
            row(390, const [
              (6, IncidentsCard()),
              (5, ModulesCard()),
              (4, AttackVectorsCard()),
            ]),
          ],
        );
          }),
        ),
      ),
    );
  }
}

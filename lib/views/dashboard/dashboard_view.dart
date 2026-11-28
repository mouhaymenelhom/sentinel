import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/controllers/traffic_monitoring_controller.dart';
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
    final monitoringState = ref.watch(trafficMonitoringProvider);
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
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(flex: items[i].$1, child: items[i].$2),
                      ],
                    ],
                  ),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Live Telemetry Status Bar
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: monitoringState.isLive ? AppColors.success : AppColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'LIVE NSL-KDD PIPELINE: ${monitoringState.totalConnections} flows ingested · '
                          'Dual AI Classification (Model 1 Gatekeeper + Model 2 Ensemble) · '
                          'Rule Engine Active',
                          style: mono(size: 11, spacing: 0.5, color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/network-analysis'),
                        icon: const Icon(LucideIcons.activity, size: 14),
                        label: const Text('Inspect Flows'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () => ref.read(trafficMonitoringProvider.notifier).toggleLive(),
                        icon: Icon(
                          monitoringState.isLive ? LucideIcons.circleStop : LucideIcons.circlePlay,
                          size: 14,
                        ),
                        label: Text(monitoringState.isLive ? 'Stop Stream' : 'Live Capture'),
                        style: FilledButton.styleFrom(
                          backgroundColor: monitoringState.isLive ? AppColors.danger : AppColors.success,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                ),

                // KPI Grid
                AdaptiveGrid(
                  spanLastIfOdd: true,
                  columnsFor: (w) => w >= 1150 ? 5 : (w >= 760 ? 3 : 2),
                  children: [for (final k in data.kpis) KpiTile(metric: k)],
                ),
                const SizedBox(height: 12),

                // Trends, Triage, and Posture
                row(330, const [
                  (5, TrendsChart()),
                  (6, TriageMatrix()),
                  (4, PostureCard()),
                ]),

                // Incidents, Detection Modules, and Attack Vectors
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

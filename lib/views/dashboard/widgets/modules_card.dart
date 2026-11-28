import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/dashboard_data.dart';
import 'package:sentinel/views/widgets/adaptive_grid.dart';
import 'package:sentinel/views/widgets/panel.dart';

class ModulesCard extends ConsumerWidget {
  const ModulesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(dashboardProvider.select((d) => d.modules));
    return Panel(
      title: 'Detection Modules & Telemetry',
      subtitle: 'Active sensor coverage across 1,400 endpoints',
      trailing: Text('6/6 ONLINE',
          style: mono(size: 11, weight: FontWeight.w600, color: AppColors.success)),
      child: AdaptiveGrid(
        gap: 10,
        columnsFor: (w) => w < 380 ? 1 : 2,
        children: [for (final m in modules) _tile(m)],
      ),
    );
  }

  Widget _tile(DetectionModule m) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(m.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 6),
            Text(m.status, style: mono(size: 11, color: m.color)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: m.value,
              minHeight: 5,
              color: m.color,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 8),
          Text(m.caption,
              overflow: TextOverflow.ellipsis,
              style: mono(size: 10.5, color: AppColors.textSecondary)),
        ]),
      );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/views/widgets/panel.dart';

String _fmt(int n) => n.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

class AttackVectorsCard extends ConsumerWidget {
  const AttackVectorsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vectors = ref.watch(dashboardProvider.select((d) => d.vectors));
    final max = vectors.first.count;
    return Panel(
      title: 'Attack Vector Distribution',
      subtitle: 'Classified telemetry categories',
      trailing: Text('24H',
          style: mono(size: 11, weight: FontWeight.w600, color: AppColors.primary)),
      child: Column(children: [
        for (final v in vectors)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: Text(v.name,
                      overflow: TextOverflow.ellipsis,
                      style: mono(size: 12, weight: FontWeight.w600)),
                ),
                Text(_fmt(v.count), style: mono(size: 12, color: v.color)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: v.count / max,
                  minHeight: 5,
                  color: v.color,
                  backgroundColor: AppColors.border,
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

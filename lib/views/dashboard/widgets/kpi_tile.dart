import 'package:flutter/material.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/app_theme.dart';
import 'package:sentinel/models/dashboard_data.dart';

class KpiTile extends StatelessWidget {
  const KpiTile({super.key, required this.metric});

  final KpiMetric metric;

  @override
  Widget build(BuildContext context) {
    final label = metric.label;
    final value = metric.value;
    final sub = metric.sub;
    final icon = metric.icon;
    final accent = metric.accent;
    final valueColor = metric.valueColor ?? AppColors.textPrimary;
    final stats = metric.stats;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary)),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: accent.withOpacity(0.3)),
                ),
                child: Icon(icon, size: 14, color: accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(value,
                  style: mono(size: 24, weight: FontWeight.w700, color: valueColor)),
              if (sub != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(sub!,
                      style: mono(size: 11, color: metric.subColor ?? accent)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 4,
              children: [
                for (final s in stats)
                  Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '${s.label}: ',
                        style: mono(size: 11, color: AppColors.textSecondary)),
                    TextSpan(
                        text: s.value,
                        style: mono(
                            size: 11, weight: FontWeight.w700, color: s.color ?? AppColors.textPrimary)),
                  ])),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

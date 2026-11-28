import 'package:flutter/material.dart';

import 'package:sentinel/core/theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, required this.color, this.dot = true});

  final String label;
  final Color color;
  final bool dot;

  factory StatusBadge.attack() => const StatusBadge('Attack', color: AppColors.danger);
  factory StatusBadge.normal() => const StatusBadge('Normal', color: AppColors.success);
  factory StatusBadge.warning(String l) => StatusBadge(l, color: AppColors.warning);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

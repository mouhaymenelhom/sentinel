import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_theme.dart';

/// Base card: rounded, subtle border, optional title + overflow menu.
class SentinelCard extends StatelessWidget {
  const SentinelCard({
    super.key,
    this.title,
    this.trailing,
    this.showMenu = false,
    this.padding = const EdgeInsets.all(20),
    required this.child,
  });

  final String? title;
  final Widget? trailing;
  final bool showMenu;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(title!,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
                if (trailing != null) trailing!,
                if (showMenu)
                  const Icon(LucideIcons.ellipsis,
                      size: 18, color: AppColors.textMuted),
              ],
            ),
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}

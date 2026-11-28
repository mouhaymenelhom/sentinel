import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/session_controller.dart';
import 'package:sentinel/core/constants/nav_items.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';

class Sidebar extends ConsumerWidget {
  const Sidebar({super.key, required this.location, this.onNavigate, this.width = 260});
  final String location;
  final VoidCallback? onNavigate;
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);

    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const _Brand(),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final s in navSections) ..._section(context, s, role),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                        color: AppColors.success, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text('ALL SYSTEMS OPERATIONAL',
                    style: mono(size: 10, spacing: 0.8, color: AppColors.textSecondary)),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(BuildContext context, NavSection s, role) {
    final visible = s.items.where((i) => i.roles.contains(role)).toList();
    if (visible.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Text(s.title,
            style: mono(size: 10, spacing: 1.6, color: AppColors.textMuted)),
      ),
      for (final item in visible)
        _NavTile(
          item: item,
          selected: location.startsWith(item.path),
          onTap: () {
            context.go(item.path);
            onNavigate?.call();
          },
        ),
    ];
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.primary.withOpacity(0.6)),
          ),
          child: const Icon(LucideIcons.shield, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('SENTINEL',
              style: TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 0.5)),
          Text('SECURITY OPERATIONS CENTER',
              overflow: TextOverflow.ellipsis,
              style: mono(size: 8.5, spacing: 1, color: AppColors.textSecondary)),
        ]),
        ),
      ]),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.item, required this.selected, required this.onTap});
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    final badgeColor = item.badgeColor ?? AppColors.primary;
    return InkWell(
      onTap: onTap,
      hoverColor: AppColors.cardHover,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.10) : null,
          border: Border(
            left: BorderSide(
                width: 3, color: selected ? AppColors.primary : Colors.transparent),
          ),
        ),
        child: Row(children: [
          Icon(item.icon, size: 17, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(item.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
          ),
          if (item.badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(item.badge!,
                  style: mono(size: 9.5, weight: FontWeight.w700, color: badgeColor)),
            ),
        ]),
      ),
    );
  }
}

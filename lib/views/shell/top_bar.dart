import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/session_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/session_state.dart';
import 'package:sentinel/models/user_role.dart';

const _searchHint = 'Search IP, CVE, host, incident #124…';

class TopBar extends ConsumerWidget {
  const TopBar({super.key, required this.title, this.onMenu});
  final String title;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = MediaQuery.sizeOf(context).width < 700;

    return LayoutBuilder(builder: (context, box) {
    final w = box.maxWidth; // width left next to the sidebar
    final showSearch = !phone && w >= 780;
    final showName = w >= 920;
    final showIngest = w >= 1120;

    return Container(
      height: 60,
      padding: EdgeInsets.symmetric(horizontal: phone ? 4 : 16),
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(children: [
        if (onMenu != null)
          IconButton(onPressed: onMenu, icon: const Icon(LucideIcons.menu, size: 20)),
        if (phone)
          Expanded(
            child: Text(title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          )
        else ...[
          const _EnvChip(),
          const SizedBox(width: 12),
          if (showSearch)
            const Expanded(child: _SearchField())
          else
            const Spacer(),
        ],
        if (showIngest) ...[
          Text.rich(TextSpan(children: [
            TextSpan(text: 'INGEST: ', style: mono(size: 11, color: AppColors.textSecondary)),
            TextSpan(
                text: '48.2k eps',
                style: mono(size: 11, weight: FontWeight.w700, color: AppColors.cyan)),
            TextSpan(text: '   LATENCY: ', style: mono(size: 11, color: AppColors.textSecondary)),
            TextSpan(
                text: '11ms',
                style: mono(size: 11, weight: FontWeight.w700, color: AppColors.success)),
          ])),
          const SizedBox(width: 16),
        ],
        if (phone)
          IconButton(
            onPressed: () => _openSearch(context),
            icon: const Icon(LucideIcons.search, size: 19),
          ),
        _CritMenu(compact: phone),
        SizedBox(width: phone ? 4 : 12),
        _ProfileMenu(showName: showName),
        SizedBox(width: phone ? 8 : 0),
      ]),
    );
    });
  }

  void _openSearch(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.viewInsetsOf(ctx).bottom + 16),
        child: const TextField(
          autofocus: true,
          decoration: InputDecoration(
            hintText: _searchHint,
            prefixIcon: Icon(LucideIcons.search, size: 16),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: const SizedBox(
          height: 38,
          child: TextField(
            style: TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: _searchHint,
              prefixIcon: Icon(LucideIcons.search, size: 16),
              isDense: true,
            ),
          ),
        ),
      ),
    );
  }
}

class _EnvChip extends ConsumerWidget {
  const _EnvChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    return PopupMenuButton<String>(
      tooltip: 'Environment',
      offset: const Offset(0, 44),
      onSelected: ref.read(sessionProvider.notifier).setEnvironment,
      itemBuilder: (_) => [
        for (final e in environments)
          PopupMenuItem(value: e, child: Text(e, style: mono(size: 12))),
      ],
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                  color: AppColors.success, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text('ENV: ', style: mono(size: 11, color: AppColors.textSecondary)),
          Text(env, style: mono(size: 11.5, weight: FontWeight.w700)),
          const SizedBox(width: 6),
          const Icon(LucideIcons.chevronDown, size: 14, color: AppColors.textSecondary),
        ]),
      ),
    );
  }
}

class _CritMenu extends StatelessWidget {
  const _CritMenu({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const items = [
      ('Critical: Multi-stage exfiltration (#124)', '2m ago', AppColors.danger),
      ('Critical: C2 beacon on 10.24.8.19', '9m ago', AppColors.danger),
      ('High: SMB lateral movement (#123)', '21m ago', AppColors.primary),
    ];
    return PopupMenuButton<int>(
      tooltip: 'Critical alerts',
      offset: const Offset(0, 44),
      itemBuilder: (_) => [
        for (final n in items)
          PopupMenuItem(
            child: Row(children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: n.$3, shape: BoxShape.circle)),
              const SizedBox(width: 12),
              Flexible(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(n.$1, style: const TextStyle(fontSize: 13)),
                  Text(n.$2, style: mono(size: 10, color: AppColors.textMuted)),
                ]),
              ),
            ]),
          ),
      ],
      child: compact
          ? Padding(
              padding: const EdgeInsets.all(8),
              child: Stack(clipBehavior: Clip.none, children: [
                const Icon(LucideIcons.bell, size: 20),
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(8)),
                    child: Text('3',
                        style: mono(size: 9, weight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ]),
            )
          : Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.danger.withOpacity(0.4)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(LucideIcons.bell, size: 15, color: AppColors.danger),
                const SizedBox(width: 8),
                Text('3 CRIT',
                    style: mono(size: 11.5, weight: FontWeight.w700, color: AppColors.danger)),
              ]),
            ),
    );
  }
}

class _ProfileMenu extends ConsumerWidget {
  const _ProfileMenu({required this.showName});
  final bool showName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return PopupMenuButton<UserRole>(
      tooltip: 'Account & role simulation',
      offset: const Offset(0, 48),
      onSelected: ref.read(sessionProvider.notifier).setRole,
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Text('${user.name}\n${user.email}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          enabled: false,
          child: Text('SIMULATE ROLE',
              style: mono(size: 10, spacing: 1, color: AppColors.textMuted)),
        ),
        for (final r in UserRole.values)
          PopupMenuItem(
            value: r,
            child: Row(children: [
              Icon(r == user.role ? LucideIcons.circleCheck : LucideIcons.circle,
                  size: 16, color: r.color),
              const SizedBox(width: 10),
              Text(r.label),
            ]),
          ),
      ],
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (showName) ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(user.name,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              Text(user.role.label.toUpperCase(),
                  style: mono(size: 10, spacing: 0.8, color: user.role.color)),
            ],
          ),
          const SizedBox(width: 10),
        ],
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(user.initials, style: mono(size: 12, weight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/iam_controller.dart';
import 'package:sentinel/core/constants/nav_items.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/iam_policy.dart';
import 'package:sentinel/models/user_role.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';

class IamView extends ConsumerWidget {
  const IamView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy = ref.watch(iamProvider);
    final controller = ref.read(iamProvider.notifier);
    final items = [for (final s in navSections) ...s.items];

    // The matrix is derived from the same role sets that guard the sidebar,
    // so it can never drift from what the app actually enforces.
    final matrix = SentinelCard(
      title: 'Role permission matrix',
      child: ScrollTable(
        columns: ['Page', for (final r in UserRole.values) r.label],
        rows: [
          for (final i in items)
            [
              Text(i.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              for (final r in UserRole.values)
                i.roles.contains(r)
                    ? const Icon(Icons.check_circle, size: 18, color: AppColors.success)
                    : const Icon(Icons.remove, size: 18, color: AppColors.textMuted),
            ],
        ],
      ),
    );

    final policies = SentinelCard(
      title: 'Security policies',
      child: Column(children: [
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Require MFA for administrators'),
            value: policy.mfaAdmins,
            onChanged: controller.setMfaAdmins),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Require MFA for all users'),
            value: policy.mfaAll,
            onChanged: controller.setMfaAll),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Lock account after 5 failed logins'),
            value: policy.lockout,
            onChanged: controller.setLockout),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Restrict console to allow-listed IPs'),
            value: policy.ipAllowList,
            onChanged: controller.setIpAllowList),
        Row(children: [
          const Expanded(child: Text('Session timeout', style: TextStyle(fontSize: 13.5))),
          DropdownButton<int>(
            value: policy.sessionTimeoutMinutes,
            underline: const SizedBox.shrink(),
            items: [for (final m in IamPolicy.timeoutOptions) DropdownMenuItem(value: m, child: Text('$m min', style: mono(size: 12)))],
            onChanged: (v) => controller.setSessionTimeout(v ?? policy.sessionTimeoutMinutes),
          ),
        ]),
      ]),
    );

    return PageScaffold(
      title: 'Identity & Access Management',
      subtitle: 'Who can see what. Switch role from the profile menu to test it.',
      children: [
        const NoticeBar(
            'Role checks here are a visual simulation. Real enforcement must happen in the backend (token + role on every API call).'),
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 900) {
            return Column(children: [policies, const SizedBox(height: 16), matrix]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 4, child: policies),
            const SizedBox(width: 16),
            Expanded(flex: 6, child: matrix),
          ]);
        }),
      ],
    );
  }
}

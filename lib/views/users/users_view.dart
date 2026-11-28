import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/users_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/user_role.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';

class UsersView extends ConsumerWidget {
  const UsersView({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final email = TextEditingController();
    var role = UserRole.viewer;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add user'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(hintText: 'Full name')),
            const SizedBox(height: 10),
            TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Email')),
            const SizedBox(height: 10),
            DropdownButton<UserRole>(
              value: role,
              isExpanded: true,
              items: [for (final r in UserRole.values) DropdownMenuItem(value: r, child: Text(r.label))],
              onChanged: (v) => setLocal(() => role = v ?? role),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    if (ok == true) {
      ref.read(usersProvider.notifier).add(name.text, email.text, role);
    }
    name.dispose();
    email.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(usersProvider.select((s) => s.visible));
    final controller = ref.read(usersProvider.notifier);

    return PageScaffold(
      title: 'User Management',
      subtitle: 'Invite people, assign roles and disable accounts.',
      actions: [
        FilledButton.icon(
            onPressed: () => _add(context, ref),
            icon: const Icon(Icons.person_add_alt_1, size: 17),
            label: const Text('Add user')),
      ],
      children: [
        const NoticeBar('Sample users held in memory - changes are not persisted. Wire to the backend user API next.'),
        SentinelCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: TextField(
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                    hintText: 'Search name or email…', prefixIcon: Icon(Icons.search, size: 18), isDense: true),
                onChanged: controller.setQuery,
              ),
            ),
            const SizedBox(height: 12),
            ScrollTable(
              columns: const ['User', 'Email', 'Role', 'Active', ''],
              rows: [
                for (final u in list)
                  [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      CircleAvatar(
                          radius: 14,
                          backgroundColor: u.role.color.withOpacity(0.15),
                          child: Text(u.name[0], style: mono(size: 12, color: u.role.color))),
                      const SizedBox(width: 10),
                      Text(u.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ]),
                    Text(u.email, style: mono(size: 11.5, color: AppColors.textSecondary)),
                    DropdownButton<UserRole>(
                      value: u.role,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final r in UserRole.values)
                          DropdownMenuItem(value: r, child: Text(r.label, style: TextStyle(fontSize: 13, color: r.color))),
                      ],
                      onChanged: (v) => controller.setRole(u.id, v ?? u.role),
                    ),
                    Switch(value: u.active, onChanged: (v) => controller.setActive(u.id, v)),
                    IconButton(
                        tooltip: 'Remove',
                        onPressed: () => controller.remove(u.id),
                        icon: const Icon(Icons.delete_outline, size: 18)),
                  ],
              ],
            ),
          ]),
        ),
      ],
    );
  }
}

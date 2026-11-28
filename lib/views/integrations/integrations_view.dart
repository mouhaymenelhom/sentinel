import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/integrations_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/views/widgets/adaptive_grid.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class IntegrationsView extends ConsumerWidget {
  const IntegrationsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(integrationsProvider);
    final controller = ref.read(integrationsProvider.notifier);
    return PageScaffold(
      title: 'Integrations & Services',
      subtitle: 'Manage Sentinel subsystems, AI services, and Firebase cloud integrations.',
      children: [
        const NoticeBar(
          'Sentinel Architecture: All communications and triage run through the built-in AI Service and Flutter predefined functions. Firebase is the sole cloud backend platform.',
        ),
        AdaptiveGrid(
          gap: 16,
          columnsFor: (w) => w >= 1000 ? 3 : (w >= 640 ? 2 : 1),
          children: [
            for (final i in items)
              SentinelCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: i.color.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(i.icon, color: i.color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(i.name,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                      StatusBadge(i.connected ? 'Active' : 'Disabled',
                          color: i.connected ? AppColors.success : AppColors.textMuted),
                    ]),
                    const SizedBox(height: 12),
                    Text(i.description,
                        style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary)),
                    const SizedBox(height: 14),
                    i.connected
                        ? OutlinedButton(
                            onPressed: () => controller.setConnected(i.id, false),
                            child: const Text('Disconnect'))
                        : FilledButton(
                            onPressed: () => controller.setConnected(i.id, true),
                            child: const Text('Connect')),
                  ]),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

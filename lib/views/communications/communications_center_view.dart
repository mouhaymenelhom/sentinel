import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sentinel/controllers/sms_controller.dart';
import 'package:sentinel/controllers/voice_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/views/widgets/adaptive_grid.dart';
import 'package:sentinel/views/widgets/kpi_card.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class CommunicationsCenterView extends ConsumerWidget {
  const CommunicationsCenterView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sms = ref.watch(smsProvider);
    final voice = ref.watch(voiceProvider);

    return PageScaffold(
      title: 'Communications Center',
      subtitle:
          'Zero-cost unified operations for Tunisian SMS (+216) and AI Voice incident escalation.',
      children: [
        const NoticeBar(
          'Zero-Cost Communications Engine: Running on Sentinel\'s built-in free SMS dispatcher and AI voice synthesis. No paid subscriptions, external accounts, or carrier fees required.',
        ),

        // 1. FREE PROVIDERS STATUS
        SentinelCard(
          title: 'Communications Engines (Free & Open)',
          child: AdaptiveGrid(
            gap: 14,
            columnsFor: (w) => w >= 900 ? 3 : (w >= 600 ? 2 : 1),
            children: const [
              _ProviderStatusCard(
                title: 'SMS Gateway',
                provider: 'Sentinel Local Gateway (Free)',
                details: 'Zero-cost in-app SMS dispatcher & device intent for +216',
                authReq: '100% Free · No paid API key required',
                icon: Icons.sms_outlined,
                accentColor: AppColors.primary,
              ),
              _ProviderStatusCard(
                title: 'AI Voice Provider',
                provider: 'Sentinel AI Voice Engine (Free)',
                details: 'Built-in conversational synthesizer (French, Tunisian Arabic, MSA)',
                authReq: '100% Free · Runs locally in Flutter',
                icon: Icons.record_voice_over_outlined,
                accentColor: AppColors.cyan,
              ),
              _ProviderStatusCard(
                title: 'VoIP & Telephony',
                provider: 'Native Device Dialer (Free)',
                details: 'Zero-cost emergency escalation calling for +216 contacts',
                authReq: '100% Free · Uses local device phone dialer',
                icon: Icons.settings_phone_outlined,
                accentColor: AppColors.info,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. SMS OPERATIONS & METRICS
        SentinelCard(
          title: 'SMS Notifications (Free Gateway)',
          trailing: TextButton.icon(
            onPressed: () => context.go('/sms'),
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: const Text('Manage SMS'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdaptiveGrid(
                gap: 12,
                columnsFor: (w) => w >= 900 ? 4 : (w >= 500 ? 2 : 1),
                children: [
                  KpiCard(
                    label: 'Total Sent',
                    value: '${sms.totalSent}',
                    icon: Icons.send,
                    color: AppColors.info,
                  ),
                  KpiCard(
                    label: 'Delivered',
                    value: '${sms.deliveredCount}',
                    icon: Icons.done_all,
                    color: AppColors.success,
                  ),
                  KpiCard(
                    label: 'Pending',
                    value: '${sms.pendingCount}',
                    icon: Icons.hourglass_top,
                    color: AppColors.warning,
                  ),
                  KpiCard(
                    label: 'Failed',
                    value: '${sms.failedCount}',
                    icon: Icons.error_outline,
                    color: AppColors.danger,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Recent SMS Delivery History',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
              ),
              const SizedBox(height: 10),
              ScrollTable(
                columns: const ['Time', 'Recipient', 'Language', 'Message', 'Status'],
                rows: [
                  for (final e in sms.log)
                    [
                      Text(e.time, style: mono(size: 11.5)),
                      Text(e.to, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(e.language, style: mono(size: 10, weight: FontWeight.w700)),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Text(
                          e.text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      StatusBadge(
                        e.status,
                        color: _smsStatusColor(e.status),
                      ),
                    ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 3. AI VOICE & ESCALATION OPERATIONS
        SentinelCard(
          title: 'AI Voice & Escalation Calls',
          trailing: TextButton.icon(
            onPressed: () => context.go('/voice'),
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: const Text('Manage Voice'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdaptiveGrid(
                gap: 12,
                columnsFor: (w) => w >= 1000 ? 5 : (w >= 600 ? 3 : 2),
                children: [
                  KpiCard(
                    label: 'Total Calls',
                    value: '${voice.totalCalls}',
                    icon: Icons.phone_in_talk,
                    color: AppColors.cyan,
                  ),
                  KpiCard(
                    label: 'Successful',
                    value: '${voice.successfulCalls}',
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                  ),
                  KpiCard(
                    label: 'Failed / Escalated',
                    value: '${voice.failedCalls}',
                    icon: Icons.phone_missed,
                    color: AppColors.danger,
                  ),
                  KpiCard(
                    label: 'Total Duration',
                    value: voice.totalDuration,
                    icon: Icons.timer_outlined,
                    color: AppColors.purple,
                  ),
                  const KpiCard(
                    label: 'AI Agent Status',
                    value: 'Active · Free',
                    icon: Icons.smart_toy_outlined,
                    color: AppColors.success,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Recent Call History',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
              ),
              const SizedBox(height: 10),
              ScrollTable(
                columns: const ['Time', 'Recipient', 'Reason', 'Duration', 'Language', 'Status'],
                rows: [
                  for (final c in voice.calls)
                    [
                      Text(c.time, style: mono(size: 11.5)),
                      Text(c.to, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                      Text(c.reason, style: const TextStyle(fontSize: 12.5)),
                      Text(c.duration, style: mono(size: 11.5, color: AppColors.textSecondary)),
                      Text(c.language, style: const TextStyle(fontSize: 12)),
                      StatusBadge(c.outcome, color: c.color),
                    ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Color _smsStatusColor(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('failed') || lower.contains('échec')) {
      return AppColors.danger;
    }
    if (lower.contains('pending') || lower.contains('sending') || lower.contains('attente')) {
      return AppColors.warning;
    }
    if (lower.contains('delivered') || lower.contains('sent') || lower.contains('livré')) {
      return AppColors.success;
    }
    return AppColors.info;
  }
}

class _ProviderStatusCard extends StatelessWidget {
  const _ProviderStatusCard({
    required this.title,
    required this.provider,
    required this.details,
    required this.authReq,
    required this.icon,
    required this.accentColor,
  });

  final String title;
  final String provider;
  final String details;
  final String authReq;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accentColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                    Text(provider,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const StatusBadge('Active (Free)', color: AppColors.success, dot: true),
            ],
          ),
          const SizedBox(height: 10),
          Text(details,
              style: const TextStyle(
                  fontSize: 12, height: 1.35, color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Text('• $authReq',
              style: mono(size: 10.5, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

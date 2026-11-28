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
          'Unified operations powered by Sentinel AI Service and Flutter predefined functions for SMS (+216) and Voice escalation.',
      children: [
        const NoticeBar(
          'Communications Architecture: Running exclusively on Sentinel AI Service and Flutter predefined platform functions. Firebase is the cloud synchronization backend. Zero external paid APIs.',
        ),

        // 1. PROVIDERS STATUS
        SentinelCard(
          title: 'Communications & AI Subsystems',
          child: AdaptiveGrid(
            gap: 14,
            columnsFor: (w) => w >= 900 ? 3 : (w >= 600 ? 2 : 1),
            children: const [
              _ProviderStatusCard(
                title: 'Incident AI Dispatcher',
                provider: 'Sentinel AI Service',
                details: 'Automated multi-lingual alert synthesis, threat triage & voice scripts',
                authReq: 'Zero-cost · Local intelligence engine',
                icon: Icons.smart_toy_outlined,
                accentColor: AppColors.cyan,
              ),
              _ProviderStatusCard(
                title: 'SMS Engine',
                provider: 'Flutter Predefined SMS Intent',
                details: 'Predefined Flutter URI intent for zero-cost SMS dispatch to +216 numbers',
                authReq: 'Native Flutter predefined platform functions',
                icon: Icons.sms_outlined,
                accentColor: AppColors.primary,
              ),
              _ProviderStatusCard(
                title: 'Voice Telephony',
                provider: 'Flutter Predefined Dialer & Voice',
                details: 'Emergency escalation dialing via predefined URI & in-app AI speech playback',
                authReq: 'Native Flutter telephony functions & Firebase sync',
                icon: Icons.phone_in_talk_outlined,
                accentColor: AppColors.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. SMS OPERATIONS & METRICS
        SentinelCard(
          title: 'SMS Notifications (Sentinel AI & Flutter Predefined)',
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
                    label: 'Sentinel AI Status',
                    value: 'Active · Ready',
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
              const StatusBadge('Active', color: AppColors.success, dot: true),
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

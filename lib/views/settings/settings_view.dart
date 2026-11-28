import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/firebase_controller.dart';
import 'package:sentinel/controllers/session_controller.dart';
import 'package:sentinel/controllers/settings_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/app_settings.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final threshold = settings.confidenceThreshold;
    final user = ref.watch(currentUserProvider);
    final env = ref.watch(envProvider);
    final firebaseReady = ref.watch(firebaseReadyProvider);

    final account = SentinelCard(
      title: 'Account',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(user.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(user.email, style: mono(size: 11.5, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        Text('ROLE: ${user.role.label.toUpperCase()}   ·   ENV: $env',
            style: mono(size: 10.5, spacing: 0.8, color: user.role.color)),
      ]),
    );

    final detection = SentinelCard(
      title: 'Detection',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Minimum confidence to show a threat', style: TextStyle(fontSize: 13.5))),
          Text('${(threshold * 100).toStringAsFixed(0)}%', style: mono(size: 13, weight: FontWeight.w700, color: AppColors.primary)),
        ]),
        Slider(
          value: threshold,
          min: AppSettings.minThreshold,
          max: AppSettings.maxThreshold,
          divisions: 49,
          onChanged: controller.setConfidenceThreshold,
        ),
        const Text('Applies to the Threat Explorer. Higher = fewer, more certain threats.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ]),
    );

    final firebaseBackend = SentinelCard(
      title: 'Firebase Cloud Backend',
      trailing: firebaseReady.when(
        data: (ready) => StatusBadge(ready ? 'Connected' : 'Offline / Standalone',
            color: ready ? AppColors.success : AppColors.warning),
        loading: () => const StatusBadge('Connecting...', color: AppColors.info),
        error: (_, __) => const StatusBadge('Offline', color: AppColors.danger),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'Unified Cloud Platform (Firebase Auth, Cloud Functions & Firestore)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          'Sentinel uses Firebase as its sole authorized backend cloud provider for identity authentication, real-time alert synchronization, and serverless background tasks.',
          style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Project: ', style: mono(size: 11, color: AppColors.textSecondary)),
              Text('sentinel-ids-cloud', style: mono(size: 11, weight: FontWeight.w700, color: AppColors.cyan)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              Text('Region:  ', style: mono(size: 11, color: AppColors.textSecondary)),
              Text('europe-west1', style: mono(size: 11, color: AppColors.textSecondary)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              Text('Mode:    ', style: mono(size: 11, color: AppColors.textSecondary)),
              Text('Zero-cost serverless + Flutter Native', style: mono(size: 11, color: AppColors.success)),
            ]),
          ]),
        ),
      ]),
    );

    final prefs = SentinelCard(
      title: 'Preferences',
      child: Column(children: [
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Daily email digest'),
            value: settings.dailyDigest,
            onChanged: controller.setDailyDigest),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Compact tables'),
            value: settings.compactTables,
            onChanged: controller.setCompactTables),
      ]),
    );

    return PageScaffold(
      title: 'Settings',
      subtitle: 'Personal and detection preferences.',
      children: [
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 900) {
            return Column(children: [
              account, const SizedBox(height: 16), detection, const SizedBox(height: 16),
              firebaseBackend, const SizedBox(height: 16), prefs,
            ]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [account, const SizedBox(height: 16), firebaseBackend])),
            const SizedBox(width: 16),
            Expanded(child: Column(children: [detection, const SizedBox(height: 16), prefs])),
          ]);
        }),
        const SizedBox(height: 20),
        Text('SENTINEL v0.1.0 · UI prototype', style: mono(size: 10.5, color: AppColors.textMuted)),
      ],
    );
  }
}

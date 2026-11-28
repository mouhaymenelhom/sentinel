import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/session_controller.dart';
import 'package:sentinel/controllers/settings_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/app_settings.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  late final TextEditingController _url;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: ref.read(settingsProvider).apiUrl);
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final threshold = settings.confidenceThreshold;
    final user = ref.watch(currentUserProvider);
    final env = ref.watch(envProvider);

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

    final backend = SentinelCard(
      title: 'Backend',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          controller: _url,
          style: mono(size: 12.5),
          decoration: const InputDecoration(labelText: 'FastAPI base URL'),
          onSubmitted: controller.setApiUrl,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () {
            controller.setApiUrl(_url.text);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Saved for this session'), behavior: SnackBarBehavior.floating));
          },
          child: const Text('Save'),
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
              backend, const SizedBox(height: 16), prefs,
            ]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [account, const SizedBox(height: 16), backend])),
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

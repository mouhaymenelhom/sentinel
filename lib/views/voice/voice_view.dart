import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/voice_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/voice.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class VoiceView extends ConsumerWidget {
  const VoiceView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voice = ref.watch(voiceProvider);
    final controller = ref.read(voiceProvider.notifier);

    void testCall() {
      controller.placeTestCall();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Test call simulated via Sentinel Free AI Voice Engine.'),
          behavior: SnackBarBehavior.floating));
    }

    final policy = SentinelCard(
      title: 'Call policy & AI Agent',
      trailing: const StatusBadge('Active (Free)', color: AppColors.success, dot: true),
      child: Column(children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('Auto-call on Critical alerts'),
          value: voice.autoCall,
          onChanged: controller.setAutoCall,
        ),
        Row(children: [
          const Expanded(child: Text('Retries before escalating', style: TextStyle(fontSize: 13.5))),
          IconButton(
              onPressed: voice.retries > VoiceState.minRetries
                  ? () => controller.changeRetries(-1)
                  : null,
              icon: const Icon(Icons.remove_circle_outline, size: 20)),
          Text('${voice.retries}', style: mono(size: 14, weight: FontWeight.w700)),
          IconButton(
              onPressed: voice.retries < VoiceState.maxRetries
                  ? () => controller.changeRetries(1)
                  : null,
              icon: const Icon(Icons.add_circle_outline, size: 20)),
        ]),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
              onPressed: testCall,
              icon: const Icon(Icons.phone_in_talk, size: 16),
              label: const Text('Place test call (+216) (Free)')),
        ),
      ]),
    );

    final aiSpeechPreview = SentinelCard(
      title: 'AI Spoken Incident Explanation',
      trailing: DropdownButton<String>(
        value: voice.selectedLanguage,
        underline: const SizedBox.shrink(),
        items: const [
          DropdownMenuItem(value: 'fr', child: Text('Français (FR)', style: TextStyle(fontSize: 12.5))),
          DropdownMenuItem(value: 'ar_tn', child: Text('العربية (لهجة تونسية)', style: TextStyle(fontSize: 12.5))),
          DropdownMenuItem(value: 'ar', child: Text('العربية الفصحى (MSA)', style: TextStyle(fontSize: 12.5))),
        ],
        onChanged: (v) {
          if (v != null) controller.setLanguage(v);
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Synthesized incident script voiced by Sentinel AI to the on-call engineer:',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              voice.spokenIncidentExplanation,
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Provider: Sentinel Built-in AI Voice (Free) · Telephony: Native Device Dialer (+216)',
            style: mono(size: 10.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );

    final chain = SentinelCard(
      title: 'Escalation chain (+216)',
      child: Column(children: [
        for (var i = 0; i < voice.chain.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary.withOpacity(0.15),
                child: Text('${i + 1}', style: mono(size: 12, color: AppColors.primary))),
            title: Text(voice.chain[i].name),
            subtitle: Text('${voice.chain[i].role} · ${voice.chain[i].phone}',
                style: mono(size: 10.5, color: AppColors.textSecondary)),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                  onPressed: () => controller.moveContact(i, -1),
                  icon: const Icon(Icons.arrow_upward, size: 17)),
              IconButton(
                  onPressed: () => controller.moveContact(i, 1),
                  icon: const Icon(Icons.arrow_downward, size: 17)),
            ]),
          ),
      ]),
    );

    final log = SentinelCard(
      title: 'Call log',
      child: ScrollTable(
        columns: const ['Time', 'Contact', 'Reason', 'Duration', 'Language', 'Outcome'],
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
    );

    return PageScaffold(
      title: 'Voice & Calls',
      subtitle: 'Free built-in AI voice incident escalation for Tunisian numbers (+216).',
      children: [
        const NoticeBar('Zero-Cost Voice: Free built-in AI Voice synthesis and native escalation dialer for Tunisian numbers (+216).'),
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 900) {
            return Column(children: [policy, const SizedBox(height: 16), aiSpeechPreview, const SizedBox(height: 16), chain]);
          }
          return Column(
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 5, child: policy),
                const SizedBox(width: 16),
                Expanded(flex: 6, child: aiSpeechPreview),
              ]),
              const SizedBox(height: 16),
              chain,
            ],
          );
        }),
        const SizedBox(height: 16),
        log,
      ],
    );
  }
}

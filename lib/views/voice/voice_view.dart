import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/voice_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/voice.dart';
import 'package:sentinel/services/native_voice_service.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class VoiceView extends ConsumerStatefulWidget {
  const VoiceView({super.key});

  @override
  ConsumerState<VoiceView> createState() => _VoiceViewState();
}

class _VoiceViewState extends ConsumerState<VoiceView> {
  final TextEditingController _assistantInput = TextEditingController();
  String? _assistantResponse;

  @override
  void dispose() {
    _assistantInput.dispose();
    super.dispose();
  }

  void _askAssistant(String query, NativeVoiceService service) {
    if (query.trim().isEmpty) return;
    final res = service.processVoiceQuery(query);
    setState(() {
      _assistantResponse = res;
    });
    // Speak response locally
    service.speakLocally(text: res);
  }

  @override
  Widget build(BuildContext context) {
    final voice = ref.watch(voiceProvider);
    final controller = ref.read(voiceProvider.notifier);
    final voiceService = ref.read(nativeVoiceServiceProvider);

    Future<void> testCall() async {
      final target = voice.chain.isNotEmpty
          ? voice.chain.first.phone
          : '+216 20 000 002';
      final result = await voiceService.openNativeDialer(target);
      controller.placeTestCall();
      if (context.mounted && result.message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message!), behavior: SnackBarBehavior.floating),
        );
      }
    }

    final policy = SentinelCard(
      title: 'Call policy & Native Dialer',
      trailing: const StatusBadge('Active · Native Dialer', color: AppColors.success, dot: true),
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
              label: const Text('Lancer appel d\'urgence (Composeur natif +216)')),
        ),
      ]),
    );

    final aiSpeechPreview = SentinelCard(
      title: 'Local Text-to-Speech Briefing',
      trailing: DropdownButton<String>(
        value: voice.selectedLanguage,
        underline: const SizedBox.shrink(),
        items: const [
          DropdownMenuItem(value: 'fr', child: Text('Français (FR)', style: TextStyle(fontSize: 12.5))),
          DropdownMenuItem(value: 'ar_tn', child: Text('العربية (لهجة تونسية)', style: TextStyle(fontSize: 12.5))),
          DropdownMenuItem(value: 'ar', child: Text('العربية الفصحى (MSA)', style: TextStyle(fontSize: 12.5))),
          DropdownMenuItem(value: 'en', child: Text('English (EN)', style: TextStyle(fontSize: 12.5))),
        ],
        onChanged: (v) {
          if (v != null) controller.setLanguage(v);
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Script d\'incident synthétisé localement pour le briefing vocal de l\'ingénieur:',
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
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  if (voice.isBriefingPlaying) {
                    voiceService.stopSpeaking();
                    controller.toggleBriefingPlayback();
                  } else {
                    controller.toggleBriefingPlayback();
                    final langCode = voice.selectedLanguage == 'fr'
                        ? 'fr-FR'
                        : (voice.selectedLanguage == 'en' ? 'en-US' : 'ar');
                    voiceService.speakLocally(
                      text: voice.spokenIncidentExplanation,
                      languageCode: langCode,
                    );
                  }
                },
                icon: Icon(
                  voice.isBriefingPlaying ? Icons.stop_circle : Icons.volume_up,
                  size: 16,
                  color: voice.isBriefingPlaying ? AppColors.danger : AppColors.primary,
                ),
                label: Text(
                  voice.isBriefingPlaying ? 'Arrêter la synthèse vocale' : 'Écouter via TTS local',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              if (voice.isBriefingPlaying) ...[
                const SizedBox(width: 12),
                const Icon(Icons.graphic_eq, size: 20, color: AppColors.success),
                const SizedBox(width: 6),
                const Text('Synthèse vocale locale active (Flutter TTS)...',
                    style: TextStyle(fontSize: 11.5, color: AppColors.success, fontStyle: FontStyle.italic)),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Technologie: Flutter TTS local · Téléphonie: Schéma URI pré-défini tel:+216',
            style: mono(size: 10.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );

    final localAssistant = SentinelCard(
      title: 'Local Voice Assistant (Device-Only)',
      trailing: const StatusBadge('Offline · 100% Local', color: AppColors.cyan),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Assistant vocal fonctionnant entièrement sur l\'appareil avec règles déterministes. Aucun service cloud, aucune clé API requise.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                avatar: const Icon(Icons.security, size: 14),
                label: const Text('Statut de sécurité', style: TextStyle(fontSize: 11)),
                onPressed: () => _askAssistant('status', voiceService),
              ),
              ActionChip(
                avatar: const Icon(Icons.crisis_alert, size: 14),
                label: const Text('Menaces en cours', style: TextStyle(fontSize: 11)),
                onPressed: () => _askAssistant('menaces', voiceService),
              ),
              ActionChip(
                avatar: const Icon(Icons.phone_forwarded, size: 14),
                label: const Text('Appeler responsable', style: TextStyle(fontSize: 11)),
                onPressed: () => _askAssistant('call lead', voiceService),
              ),
              ActionChip(
                avatar: const Icon(Icons.map_outlined, size: 14),
                label: const Text('Carte des sites', style: TextStyle(fontSize: 11)),
                onPressed: () => _askAssistant('carte', voiceService),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _assistantInput,
                  style: const TextStyle(fontSize: 12.5),
                  decoration: const InputDecoration(
                    hintText: 'Poser une question à l\'assistant local (ex: statut, menaces…)',
                    isDense: true,
                    prefixIcon: Icon(Icons.mic_none, size: 18),
                  ),
                  onSubmitted: (v) {
                    _askAssistant(v, voiceService);
                    _assistantInput.clear();
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  _askAssistant(_assistantInput.text, voiceService);
                  _assistantInput.clear();
                },
                child: const Text('Envoyer'),
              ),
            ],
          ),
          if (_assistantResponse != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withOpacity(0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.smart_toy_outlined, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _assistantResponse!,
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
                tooltip: 'Composer',
                onPressed: () async {
                  final res = await voiceService.openNativeDialer(voice.chain[i].phone);
                  if (context.mounted && res.message != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(res.message!), behavior: SnackBarBehavior.floating),
                    );
                  }
                },
                icon: const Icon(Icons.phone, size: 17, color: AppColors.success),
              ),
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
      subtitle: 'Native device dialer escalation and local text-to-speech briefing. Zero external voice APIs.',
      children: [
        const NoticeBar(
          'Native Telephony: Calls open through the device\'s native dialer (tel:+216). Voice briefings are spoken locally via Flutter TTS. Zero Twilio, zero cloud voice APIs.',
        ),
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 900) {
            return Column(children: [
              policy, const SizedBox(height: 16),
              aiSpeechPreview, const SizedBox(height: 16),
              localAssistant, const SizedBox(height: 16),
              chain,
            ]);
          }
          return Column(
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 5, child: policy),
                const SizedBox(width: 16),
                Expanded(flex: 6, child: aiSpeechPreview),
              ]),
              const SizedBox(height: 16),
              localAssistant,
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

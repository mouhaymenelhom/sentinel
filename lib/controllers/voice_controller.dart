import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/voice.dart';

/// State + actions of the Voice & Calls screen (Free built-in speech engine & native dialer).
/// Auto-disposed: data is page-scoped and not persisted.
class VoiceController extends AutoDisposeNotifier<VoiceState> {
  @override
  VoiceState build() => const VoiceState(
        autoCall: true,
        retries: 2,
        agentStatus: 'Ready · Free Engine',
        selectedLanguage: 'fr',
        chain: [
          EscalationContact('SOC Supervisor Tunis', 'Level 1 · Incident Lead', '+216 20 000 002'),
          EscalationContact('Sami Ben Amor', 'Level 2 · Security Analyst Lead', '+216 98 000 001'),
          EscalationContact('Inès Khemir', 'Level 3 · CISO / Admin', '+216 22 000 003'),
        ],
        calls: [
          CallLogEntry(
            '09:41',
            'SOC Supervisor Tunis',
            'Critical · DoS Incident #124',
            'Answered',
            AppColors.success,
            duration: '01:45',
            language: 'Français',
          ),
          CallLogEntry(
            '02:17',
            'SOC Supervisor Tunis',
            'Critical · Incident #119',
            'No answer → escalated',
            AppColors.warning,
            duration: '00:32',
            language: 'Tunisian Arabic',
          ),
          CallLogEntry(
            '02:19',
            'Sami Ben Amor',
            'Escalation · Incident #119',
            'Answered',
            AppColors.success,
            duration: '02:10',
            language: 'Français',
          ),
        ],
      );

  void setAutoCall(bool v) => state = state.copyWith(autoCall: v);

  void setLanguage(String lang) =>
      state = state.copyWith(selectedLanguage: lang);

  void changeRetries(int delta) {
    final next = (state.retries + delta)
        .clamp(VoiceState.minRetries, VoiceState.maxRetries)
        .toInt();
    state = state.copyWith(retries: next);
  }

  /// Moves the contact at [index] up (-1) or down (+1) the escalation chain.
  void moveContact(int index, int delta) {
    final j = index + delta;
    if (j < 0 || j >= state.chain.length) return;
    final next = [...state.chain];
    next.insert(j, next.removeAt(index));
    state = state.copyWith(chain: next);
  }

  void placeTestCall() => state = state.copyWith(calls: [
        CallLogEntry(
          'now',
          state.chain.isNotEmpty ? state.chain.first.name : 'SOC Lead',
          'Test call (Free Built-in Voice Engine)',
          'Completed',
          AppColors.success,
          duration: '00:45',
          language: state.selectedLanguage == 'ar_tn'
              ? 'Tunisian Arabic'
              : (state.selectedLanguage == 'ar' ? 'العربية' : 'Français'),
        ),
        ...state.calls,
      ]);
}

final voiceProvider = NotifierProvider.autoDispose<VoiceController, VoiceState>(
    VoiceController.new);

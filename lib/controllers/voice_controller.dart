import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/voice.dart';
import 'package:sentinel/services/ai_service.dart';

/// State + actions of the Voice & Calls screen powered by
/// Sentinel AI Service and Flutter predefined functions.
/// Auto-disposed: data is page-scoped and not persisted.
class VoiceController extends AutoDisposeNotifier<VoiceState> {
  @override
  VoiceState build() => const VoiceState(
        autoCall: true,
        retries: 2,
        agentStatus: 'Ready · Sentinel AI Voice',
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

  /// Toggles in-app AI voice briefing playback
  void toggleBriefingPlayback() {
    state = state.copyWith(isBriefingPlaying: !state.isBriefingPlaying);
  }

  /// Places a test call dispatched via Sentinel AI Service & Flutter predefined functions.
  void placeTestCall() {
    final aiService = ref.read(aiServiceProvider);
    final target = state.chain.isNotEmpty ? state.chain.first : const EscalationContact('SOC Lead', 'Lead', '+216 20 000 002');
    
    // Invoke Flutter predefined telephony intent & haptics asynchronously
    aiService.initiateVoiceCallViaFlutterPredefined(
      to: target.phone,
      spokenScript: state.spokenIncidentExplanation,
      language: state.selectedLanguage,
    );

    state = state.copyWith(calls: [
      CallLogEntry(
        'now',
        target.name,
        'Test call (Sentinel AI Service & Flutter Dialer)',
        'Completed',
        AppColors.success,
        duration: '00:45',
        language: state.selectedLanguage == 'ar_tn'
            ? 'Tunisian Arabic'
            : (state.selectedLanguage == 'ar'
                ? 'العربية'
                : (state.selectedLanguage == 'en' ? 'English' : 'Français')),
      ),
      ...state.calls,
    ]);
  }
}

final voiceProvider = NotifierProvider.autoDispose<VoiceController, VoiceState>(
    VoiceController.new);

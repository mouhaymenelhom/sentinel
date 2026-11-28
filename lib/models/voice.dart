import 'package:flutter/painting.dart';

class EscalationContact {
  const EscalationContact(this.name, this.role, this.phone);
  final String name, role, phone;
}

class CallLogEntry {
  const CallLogEntry(
    this.time,
    this.to,
    this.reason,
    this.outcome,
    this.color, {
    this.duration = '01:24',
    this.language = 'Français',
  });
  final String time, to, reason, outcome;
  final Color color;
  final String duration;
  final String language;
}

/// Everything the Voice & Calls screen edits.
class VoiceState {
  const VoiceState({
    required this.autoCall,
    required this.retries,
    required this.chain,
    required this.calls,
    this.agentStatus = 'Standby · Ready',
    this.selectedLanguage = 'fr',
  });

  static const minRetries = 0;
  static const maxRetries = 5;

  final bool autoCall;
  final int retries;
  final List<EscalationContact> chain;
  final List<CallLogEntry> calls;
  final String agentStatus;
  final String selectedLanguage;

  /// Voice call metrics
  int get totalCalls => calls.length;
  int get successfulCalls => calls
      .where((c) =>
          c.outcome.toLowerCase().contains('answered') ||
          c.outcome.toLowerCase().contains('completed') ||
          c.outcome.toLowerCase().contains('répondu'))
      .length;
  int get failedCalls => calls
      .where((c) =>
          c.outcome.toLowerCase().contains('no answer') ||
          c.outcome.toLowerCase().contains('failed') ||
          c.outcome.toLowerCase().contains('échec'))
      .length;
  String get totalDuration => '04m 12s';

  /// AI spoken explanation based on selected language
  String get spokenIncidentExplanation {
    switch (selectedLanguage) {
      case 'ar_tn':
        return 'تنبيه أمني عاجل من سينتينال. فما هجوم DoS قوي على السيرفور SRV-DB-09 بنسبة تأكيد 97 بالميا. يرجى التدخل الفوري.';
      case 'ar':
        return 'تنبيه أمني عاجل من نظام سنتينل. تم رصد هجوم حجب الخدمة على الخادم الرئيسي بقوة تأكيد 97 بالمائة. يرجى اتخاذ الإجراءات اللازمة.';
      case 'fr':
      default:
        return 'Alerte de sécurité critique SENTINEL. Attaque DoS détectée sur le serveur SRV-DB-09 avec un niveau de confiance de 97%. Intervention requise immédiatement.';
    }
  }

  VoiceState copyWith({
    bool? autoCall,
    int? retries,
    List<EscalationContact>? chain,
    List<CallLogEntry>? calls,
    String? agentStatus,
    String? selectedLanguage,
  }) =>
      VoiceState(
        autoCall: autoCall ?? this.autoCall,
        retries: retries ?? this.retries,
        chain: chain ?? this.chain,
        calls: calls ?? this.calls,
        agentStatus: agentStatus ?? this.agentStatus,
        selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      );
}

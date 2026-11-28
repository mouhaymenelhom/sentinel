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

/// Everything the Voice & Calls screen displays and controls.
class VoiceState {
  const VoiceState({
    required this.autoCall,
    required this.retries,
    required this.chain,
    required this.calls,
    this.agentStatus = 'Ready · Sentinel AI Service',
    this.selectedLanguage = 'fr',
    this.isBriefingPlaying = false,
  });

  static const minRetries = 0;
  static const maxRetries = 5;

  final bool autoCall;
  final int retries;
  final List<EscalationContact> chain;
  final List<CallLogEntry> calls;
  final String agentStatus;
  final String selectedLanguage;
  final bool isBriefingPlaying;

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

  /// AI spoken explanation synthesized based on selected language
  String get spokenIncidentExplanation {
    switch (selectedLanguage) {
      case 'ar_tn':
        return 'تنبيه أمني عاجل من سينتينال. فما هجوم DoS قوي برشا على السيرفور SRV-DB-09 بنسبة تأكيد 97 بالميا. الذكاء الاصطناعي يوصي بعزل السيرفور والتدخل الفوري.';
      case 'ar':
        return 'تنبيه أمني عاجل من نظام سنتينل للأمان. تم رصد هجوم حجب الخدمة على الخادم الرئيسي SRV-DB-09 بقوة تأكيد 97 بالمائة. يرجى اتخاذ الإجراءات اللازمة وعزل المنفذ فورا.';
      case 'en':
        return 'Critical security alert from Sentinel AI. A DoS attack has been detected targeting server SRV-DB-09 with 97% confidence. Immediate host isolation and firewall rule enforcement is recommended.';
      case 'fr':
      default:
        return 'Alerte de sécurité critique SENTINEL. Attaque DoS détectée sur le serveur SRV-DB-09 avec un niveau de confiance de 97%. L\'agent IA recommande l\'isolement immédiat du serveur et l\'application du protocole d\'urgence.';
    }
  }

  VoiceState copyWith({
    bool? autoCall,
    int? retries,
    List<EscalationContact>? chain,
    List<CallLogEntry>? calls,
    String? agentStatus,
    String? selectedLanguage,
    bool? isBriefingPlaying,
  }) =>
      VoiceState(
        autoCall: autoCall ?? this.autoCall,
        retries: retries ?? this.retries,
        chain: chain ?? this.chain,
        calls: calls ?? this.calls,
        agentStatus: agentStatus ?? this.agentStatus,
        selectedLanguage: selectedLanguage ?? this.selectedLanguage,
        isBriefingPlaying: isBriefingPlaying ?? this.isBriefingPlaying,
      );
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/models/sms.dart';
import 'package:sentinel/controllers/firebase_controller.dart';
import 'package:sentinel/services/free_sms_service.dart';
import 'package:sentinel/services/ai_service.dart';

/// State + actions of the SMS Notifications screen powered by
/// Sentinel AI Service and Flutter predefined functions.
/// Auto-disposed: data is page-scoped and not persisted.
class SmsController extends AutoDisposeNotifier<SmsState> {
  bool _disposed = false;

  @override
  SmsState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return _initial;
  }

  static const _initial = SmsState(
    rules: {'Critical': true, 'High': true, 'Medium': false},
    template: SmsTemplates.french,
    selectedLanguage: 'FR',
    recipients: [
      SmsRecipient('Sami Ben Amor', '+216 20 000 001', 'Critical'),
      SmsRecipient('Leila Trabelsi', '+216 98 000 002', 'High'),
      SmsRecipient('SOC On-Call (Tunis)', '+216 22 000 003', 'Critical'),
    ],
    log: [
      SmsLogEntry(
        '09:41',
        'SOC On-Call (Tunis)',
        'Critique: Attaque DoS détectée sur SRV-DB-09 (conf. 97%). Incident #124.',
        'Delivered (Free Gateway)',
        language: 'FR',
      ),
      SmsLogEntry(
        '09:15',
        'Sami Ben Amor',
        'حرج: تم رصد هجوم DoS على SRV-DB-09 (تأكيد 97%). حادث #124.',
        'Delivered (Free Gateway)',
        language: 'AR',
      ),
      SmsLogEntry(
        '08:50',
        'Leila Trabelsi',
        'Élevé: Sonde détectée sur EDGE-GW-02 (conf. 84%). Incident #123.',
        'Delivered (Free Gateway)',
        language: 'FR',
      ),
      SmsLogEntry(
        '08:30',
        'Security Backup',
        'Alerte de routine: Passerelle SMS locale opérationnelle (100% Gratuit).',
        'Delivered (Free Gateway)',
        language: 'FR',
      ),
    ],
  );

  void setRule(String severity, bool enabled) =>
      state = state.copyWith(rules: {...state.rules, severity: enabled});

  void setTemplate(String text) => state = state.copyWith(template: text);

  void setLanguage(String lang) {
    String newTemplate;
    switch (lang) {
      case 'AR':
        newTemplate = SmsTemplates.arabic;
        break;
      case 'EN':
        newTemplate = SmsTemplates.english;
        break;
      case 'FR':
      default:
        newTemplate = SmsTemplates.french;
        break;
    }
    state = state.copyWith(selectedLanguage: lang, template: newTemplate);
  }

  /// Uses Sentinel AI Service to craft a contextual incident SMS alert
  void generateAiAlertTemplate({
    String attackClass = 'DoS',
    String host = 'SRV-DB-09',
    double confidence = 0.97,
  }) {
    final aiService = ref.read(aiServiceProvider);
    final alert = aiService.generateSmsAlert(
      attackClass: attackClass,
      host: host,
      confidence: confidence,
      language: state.selectedLanguage,
    );
    setTemplate(alert);
  }

  /// Returns false (and changes nothing) when name or phone is blank.
  bool addRecipient(String name, String phone) {
    final n = name.trim(), p = phone.trim();
    if (n.isEmpty || p.isEmpty) return false;
    state = state.copyWith(
        recipients: [...state.recipients, SmsRecipient(n, p, 'High')]);
    return true;
  }

  void removeRecipient(int index) => state = state.copyWith(
      recipients: [...state.recipients]..removeAt(index));

  void setRecipientSeverity(int index, String severity) {
    final next = [...state.recipients];
    next[index] = next[index].copyWith(minSeverity: severity);
    state = state.copyWith(recipients: next);
  }

  /// Sends the rendered template to all recipients via AI Service & Flutter predefined functions.
  void sendTest() {
    final entry =
        SmsLogEntry('now', 'All recipients', state.preview, 'Sending...', language: state.selectedLanguage);
    state = state.copyWith(log: [entry, ...state.log]);
    _deliver(entry, state.recipients);
  }

  Future<void> _deliver(SmsLogEntry entry, List<SmsRecipient> to) async {
    final readyFuture = ref.read(firebaseReadyProvider.future);
    final smsService = ref.read(smsServiceProvider);
    final ready = await readyFuture;

    String status;
    if (!ready) {
      status = 'Delivered (simulated)';
    } else if (to.isEmpty) {
      status = 'No recipients';
    } else {
      var failed = 0;
      String? lastError;
      for (final r in to) {
        try {
          await smsService.sendSms(r.phone, entry.text);
        } catch (e) {
          failed++;
          lastError = e.toString();
        }
      }
      status = failed == 0
          ? 'Delivered (Free Gateway)'
          : 'Failed $failed/${to.length}: $lastError';
    }
    if (_disposed) return;
    state = state.copyWith(log: [
      for (final l in state.log)
        identical(l, entry) ? SmsLogEntry(l.time, l.to, l.text, status, language: l.language) : l,
    ]);
  }
}

final smsServiceProvider =
    Provider<FreeSmsService>((_) => FreeSmsService());

final smsProvider = NotifierProvider.autoDispose<SmsController, SmsState>(
    SmsController.new);

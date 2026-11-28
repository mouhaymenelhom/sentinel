/// Severity levels an SMS rule / recipient can be tied to.
const smsSeverities = ['Critical', 'High', 'Medium'];

class SmsRecipient {
  const SmsRecipient(this.name, this.phone, this.minSeverity);
  final String name, phone, minSeverity;

  SmsRecipient copyWith({String? minSeverity}) =>
      SmsRecipient(name, phone, minSeverity ?? this.minSeverity);
}

class SmsLogEntry {
  const SmsLogEntry(
    this.time,
    this.to,
    this.text,
    this.status, {
    this.language = 'FR',
  });
  final String time, to, text, status, language;
}

/// Supported SMS notification templates for Tunisia (+216).
class SmsTemplates {
  static const french =
      '[SENTINEL] {severity}: {class} détecté sur {host} (confiance: {confidence}). Incident #{id}.';
  static const arabic =
      '[SENTINEL] {severity}: تم رصد {class} على {host} (نسبة التأكيد: {confidence}). حادث #{id}.';
  static const english =
      '[SENTINEL] {severity}: {class} detected on {host} (conf. {confidence}). Incident #{id}.';
}

/// Everything the SMS Notifications screen edits.
class SmsState {
  const SmsState({
    required this.rules,
    required this.template,
    required this.recipients,
    required this.log,
    this.selectedLanguage = 'FR',
  });

  /// Severity -> send an SMS for alerts of that severity.
  final Map<String, bool> rules;
  final String template;
  final List<SmsRecipient> recipients;
  final List<SmsLogEntry> log;
  final String selectedLanguage;

  /// SMS delivery metrics
  int get totalSent => log.length;
  int get deliveredCount => log
      .where((l) =>
          l.status.toLowerCase().contains('delivered') ||
          l.status.toLowerCase().contains('sent') ||
          l.status.toLowerCase().contains('livré'))
      .length;
  int get failedCount => log
      .where((l) =>
          l.status.toLowerCase().contains('failed') ||
          l.status.toLowerCase().contains('échec'))
      .length;
  int get pendingCount => log
      .where((l) =>
          l.status.toLowerCase().contains('pending') ||
          l.status.toLowerCase().contains('sending') ||
          l.status.toLowerCase().contains('en attente'))
      .length;

  /// The template rendered with a sample incident.
  String get preview => template
      .replaceAll('{severity}', selectedLanguage == 'AR' ? 'حرج' : 'Critical')
      .replaceAll('{class}', 'DoS')
      .replaceAll('{host}', 'SRV-DB-09')
      .replaceAll('{confidence}', '97%')
      .replaceAll('{id}', '124');

  SmsState copyWith({
    Map<String, bool>? rules,
    String? template,
    List<SmsRecipient>? recipients,
    List<SmsLogEntry>? log,
    String? selectedLanguage,
  }) =>
      SmsState(
        rules: rules ?? this.rules,
        template: template ?? this.template,
        recipients: recipients ?? this.recipients,
        log: log ?? this.log,
        selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      );
}

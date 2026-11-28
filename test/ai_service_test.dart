import 'package:flutter_test/flutter_test.dart';
import 'package:sentinel/services/ai_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AiService', () {
    final ai = AiService();

    test('assessThreat correctly identifies DoS with Critical severity', () {
      final assessment = ai.assessThreat(attackClass: 'DoS', score: 0.97, host: 'SRV-DB-09');
      expect(assessment.attackClass, 'DoS');
      expect(assessment.severity, 'Critical');
      expect(assessment.mitreTag, contains('T1499'));
      expect(assessment.recommendedAction, contains('Isolate'));
    });

    test('assessThreat identifies U2R, R2L, Probe, Normal', () {
      expect(ai.assessThreat(attackClass: 'U2R', score: 0.85).severity, 'Critical');
      expect(ai.assessThreat(attackClass: 'R2L', score: 0.80).severity, 'High');
      expect(ai.assessThreat(attackClass: 'Probe', score: 0.70).severity, 'Medium');
      expect(ai.assessThreat(attackClass: 'Normal', score: 0.99).severity, 'Info');
    });

    test('generateSmsAlert generates localized alert scripts', () {
      final fr = ai.generateSmsAlert(
          attackClass: 'DoS', host: 'SRV-DB-09', confidence: 0.97, language: 'FR', incidentId: 124);
      expect(fr, contains('SENTINEL-IA'));
      expect(fr, contains('SRV-DB-09'));
      expect(fr, contains('#124'));

      final ar = ai.generateSmsAlert(
          attackClass: 'DoS', host: 'SRV-DB-09', confidence: 0.97, language: 'AR', incidentId: 124);
      expect(ar, contains('سنتينال-IA'));
      expect(ar, contains('تنبيه'));

      final en = ai.generateSmsAlert(
          attackClass: 'DoS', host: 'SRV-DB-09', confidence: 0.97, language: 'EN', incidentId: 124);
      expect(en, contains('SENTINEL-AI Alert'));
    });

    test('generateVoiceScript creates spoken explanations in multiple languages', () {
      final frScript = ai.generateVoiceScript(
          attackClass: 'DoS', host: 'SRV-DB-09', confidence: 0.97, language: 'fr', incidentId: 124);
      expect(frScript, contains('Alerte de sécurité'));
      expect(frScript, contains('97%'));

      final tnScript = ai.generateVoiceScript(
          attackClass: 'DoS', host: 'SRV-DB-09', confidence: 0.97, language: 'ar_tn', incidentId: 124);
      expect(tnScript, contains('تنبيه أمني عاجل من سينتينال'));

      final arScript = ai.generateVoiceScript(
          attackClass: 'DoS', host: 'SRV-DB-09', confidence: 0.97, language: 'ar', incidentId: 124);
      expect(arScript, contains('نظام سنتينل'));
    });

    test('sendSmsViaFlutterPredefined validates Tunisian numbers', () async {
      expect(
        () => ai.sendSmsViaFlutterPredefined(to: '12345', body: 'Test'),
        throwsA(isA<FormatException>()),
      );

      final status = await ai.sendSmsViaFlutterPredefined(
        to: '+216 20 000 001',
        body: 'Test SMS',
      );
      expect(status, contains('Delivered'));
    });

    test('initiateVoiceCallViaFlutterPredefined triggers call', () async {
      final status = await ai.initiateVoiceCallViaFlutterPredefined(
        to: '+216 20 000 002',
        spokenScript: 'Alerte test',
        language: 'fr',
      );
      expect(status, contains('Answered'));
    });
  });
}

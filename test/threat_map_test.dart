import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sentinel/controllers/threat_map_controller.dart';
import 'package:sentinel/models/soc_location.dart';
import 'package:sentinel/services/native_sms_service.dart';
import 'package:sentinel/services/native_voice_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThreatMapController', () {
    test('initial state contains monitored Tunisian SOC locations', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(threatMapProvider);
      expect(state.locations.length, 5);
      expect(state.locations.any((l) => l.city == 'Tunis'), isTrue);
      expect(state.locations.any((l) => l.severity == 'Critical'), isTrue);
    });

    test('filter narrows visible locations', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(threatMapProvider.notifier);
      ctrl.setFilter('Critical');
      var visible = container.read(threatMapProvider).visibleLocations;
      expect(visible.every((l) => l.severity == 'Critical'), isTrue);

      ctrl.setFilter('Normal');
      visible = container.read(threatMapProvider).visibleLocations;
      expect(visible.every((l) => l.severity == 'Normal'), isTrue);
    });

    test('search query matches by city, name, and IP subnet', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(threatMapProvider.notifier);
      ctrl.setSearchQuery('Sousse');
      var visible = container.read(threatMapProvider).visibleLocations;
      expect(visible.single.city, 'Sousse');

      ctrl.setSearchQuery('192.168.10');
      visible = container.read(threatMapProvider).visibleLocations;
      expect(visible.single.city, 'Tunis');
    });

    test('selectLocation selects and deselects', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(threatMapProvider.notifier);
      final loc = container.read(threatMapProvider).locations.first;

      ctrl.selectLocation(loc);
      expect(container.read(threatMapProvider).selectedLocation?.id, loc.id);

      ctrl.selectLocation(null);
      expect(container.read(threatMapProvider).selectedLocation, isNull);
    });
  });

  group('NativeSmsService', () {
    const sms = NativeSmsService();

    test('validates phone numbers correctly', () {
      expect(sms.isValidPhoneNumber('+216 20 000 001'), isTrue);
      expect(sms.isValidPhoneNumber('20000001'), isTrue);
      expect(sms.isValidPhoneNumber(''), isFalse);
    });

    test('generates localized security templates', () {
      final fr = sms.generateEventTemplate(
        severity: 'Critical',
        attackClass: 'DoS',
        host: 'SRV-DB-09',
        confidence: 0.97,
        incidentId: 124,
        language: 'FR',
      );
      expect(fr, contains('SENTINEL Alerte'));
      expect(fr, contains('SRV-DB-09'));

      final ar = sms.generateEventTemplate(
        severity: 'Critical',
        attackClass: 'DoS',
        host: 'SRV-DB-09',
        confidence: 0.97,
        incidentId: 124,
        language: 'AR',
      );
      expect(ar, contains('سنتينال تنبيه'));
    });
  });

  group('NativeVoiceService', () {
    final voice = NativeVoiceService();

    test('deterministic local voice assistant processes queries', () {
      final statusRes = voice.processVoiceQuery('statut');
      expect(statusRes, contains('Incident #124'));

      final threatRes = voice.processVoiceQuery('menaces');
      expect(threatRes, contains('DoS'));

      final leadRes = voice.processVoiceQuery('call lead');
      expect(leadRes, contains('Sami Ben Amor'));

      final mapRes = voice.processVoiceQuery('carte');
      expect(mapRes, contains('5 centres'));
    });
  });
}

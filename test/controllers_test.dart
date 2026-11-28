import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sentinel/controllers/analysis_controller.dart';
import 'package:sentinel/controllers/history_controller.dart';
import 'package:sentinel/controllers/session_controller.dart';
import 'package:sentinel/controllers/settings_controller.dart';
import 'package:sentinel/controllers/sms_controller.dart';
import 'package:sentinel/controllers/threat_explorer_controller.dart';
import 'package:sentinel/controllers/users_controller.dart';
import 'package:sentinel/controllers/voice_controller.dart';
import 'package:sentinel/models/analysis_state.dart';
import 'package:sentinel/models/user_role.dart';
import 'package:sentinel/models/voice.dart';

ProviderContainer _container() {
  final c = ProviderContainer();
  addTearDown(c.dispose);
  return c;
}

/// Keeps an auto-dispose provider alive for the duration of a test.
void _keepAlive(ProviderContainer c, ProviderListenable<Object?> p) =>
    c.listen(p, (_, __) {}, fireImmediately: false);

void main() {
  group('AnalysisController', () {
    test('loadSample classifies rows, derives stats and records history', () async {
      final c = _container();
      await c.read(analysisProvider.notifier).loadSample();

      final a = c.read(analysisProvider);
      expect(a.hasData, isTrue);
      expect(a.total, 500);
      expect(a.attackCount + a.normalCount, a.total);
      expect(a.classCounts.values.fold<int>(0, (x, y) => x + y), a.total);
      expect(a.labelAgreement, isNotNull);

      final runs = c.read(historyProvider);
      expect(runs.length, 1);
      expect(runs.first.total, 500);
    });

    test('a malformed CSV yields an error state and no history entry', () async {
      final c = _container();
      await c.read(analysisProvider.notifier).loadCsv('bad.csv', '1,2,3');

      final a = c.read(analysisProvider);
      expect(a.hasData, isFalse);
      expect(a.error, contains('41'));
      expect(c.read(historyProvider), isEmpty);
    });

    test('exportCsv has a header plus one line per record', () async {
      final c = _container();
      final ctrl = c.read(analysisProvider.notifier);
      await ctrl.loadSample();
      expect(ctrl.exportCsv().trim().split('\n').length, 501);
    });

    test('recordsFor splits Normal and Attack', () async {
      final c = _container();
      await c.read(analysisProvider.notifier).loadSample();
      final a = c.read(analysisProvider);
      expect(a.recordsFor(ResultFilter.attack).every((r) => r.isAttack), isTrue);
      expect(a.recordsFor(ResultFilter.normal).every((r) => !r.isAttack), isTrue);
      expect(a.recordsFor(ResultFilter.all).length, a.total);
    });
  });

  group('ThreatExplorerController', () {
    test('lists attacks above the threshold, most confident first', () async {
      final c = _container();
      _keepAlive(c, threatResultsProvider);
      await c.read(analysisProvider.notifier).loadSample();

      final results = c.read(threatResultsProvider);
      expect(results.hits, isNotEmpty);
      expect(results.hits.every((r) => r.isAttack), isTrue);
      for (var i = 1; i < results.hits.length; i++) {
        expect(results.hits[i - 1].score >= results.hits[i].score, isTrue);
      }
      expect(results.visible.length, lessThanOrEqualTo(30));
    });

    test('class filter and confidence threshold narrow the list', () async {
      final c = _container();
      _keepAlive(c, threatResultsProvider);
      await c.read(analysisProvider.notifier).loadSample();
      final all = c.read(threatResultsProvider).hits.length;

      c.read(threatFilterProvider.notifier).toggleClass('DoS', false);
      final withoutDos = c.read(threatResultsProvider).hits;
      expect(withoutDos.length, lessThan(all));
      expect(withoutDos.any((r) => r.predicted == 'DoS'), isFalse);

      c.read(settingsProvider.notifier).setConfidenceThreshold(0.99);
      expect(c.read(threatResultsProvider).hits.length,
          lessThanOrEqualTo(withoutDos.length));
    });

    test('showMore reveals another page', () {
      final c = _container();
      _keepAlive(c, threatFilterProvider);
      final before = c.read(threatFilterProvider).shown;
      c.read(threatFilterProvider.notifier).showMore();
      expect(c.read(threatFilterProvider).shown, before + 50);
    });
  });

  group('SessionController', () {
    test('role switch changes page access', () {
      final c = _container();
      expect(c.read(canAccessProvider('/users')), isTrue); // admin
      c.read(sessionProvider.notifier).setRole(UserRole.viewer);
      expect(c.read(roleProvider), UserRole.viewer);
      expect(c.read(canAccessProvider('/users')), isFalse);
      expect(c.read(canAccessProvider('/dashboard')), isTrue);
    });
  });

  group('UsersController', () {
    test('add validates, update and remove work by id', () {
      final c = _container();
      _keepAlive(c, usersProvider);
      final ctrl = c.read(usersProvider.notifier);
      final start = c.read(usersProvider).users.length;

      expect(ctrl.add('', 'a@b.c', UserRole.viewer), isFalse);
      expect(ctrl.add('Zed', 'no-at-sign', UserRole.viewer), isFalse);
      expect(c.read(usersProvider).users.length, start);

      expect(ctrl.add('Zed', 'zed@sentinel.io', UserRole.viewer), isTrue);
      final zed = c.read(usersProvider).users.last;
      ctrl.setRole(zed.id, UserRole.analyst);
      ctrl.setActive(zed.id, false);
      final updated = c.read(usersProvider).users.last;
      expect(updated.role, UserRole.analyst);
      expect(updated.active, isFalse);

      ctrl.setQuery('zed');
      expect(c.read(usersProvider).visible.single.id, zed.id);

      ctrl.remove(zed.id);
      expect(c.read(usersProvider).users.length, start);
    });
  });

  group('VoiceController', () {
    test('retries stay within bounds and chain can be reordered', () {
      final c = _container();
      _keepAlive(c, voiceProvider);
      final ctrl = c.read(voiceProvider.notifier);

      ctrl.changeRetries(100);
      expect(c.read(voiceProvider).retries, VoiceState.maxRetries);
      ctrl.changeRetries(-100);
      expect(c.read(voiceProvider).retries, VoiceState.minRetries);

      final first = c.read(voiceProvider).chain.first.name;
      ctrl.moveContact(0, -1); // already first: no-op
      expect(c.read(voiceProvider).chain.first.name, first);
      ctrl.moveContact(0, 1);
      expect(c.read(voiceProvider).chain[1].name, first);
    });

    test('test call is logged first', () {
      final c = _container();
      _keepAlive(c, voiceProvider);
      c.read(voiceProvider.notifier).placeTestCall();
      expect(c.read(voiceProvider).calls.first.reason, contains('Test call'));
    });
  });

  group('SmsController', () {
    test('recipient validation and test message logging', () {
      final c = _container();
      _keepAlive(c, smsProvider);
      final ctrl = c.read(smsProvider.notifier);
      final n = c.read(smsProvider).recipients.length;

      expect(ctrl.addRecipient(' ', '123'), isFalse);
      expect(ctrl.addRecipient('Ops', '+216 20 000 009'), isTrue);
      expect(c.read(smsProvider).recipients.length, n + 1);

      ctrl.setTemplate('Alert {class} on {host}');
      ctrl.sendTest();
      expect(c.read(smsProvider).log.first.text, 'Alert DoS on SRV-DB-09');

      ctrl.removeRecipient(n);
      expect(c.read(smsProvider).recipients.length, n);
    });
  });
}

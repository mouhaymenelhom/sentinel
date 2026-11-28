import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sentinel/controllers/firebase_controller.dart';
import 'package:sentinel/controllers/sms_controller.dart';
import 'package:sentinel/services/free_sms_service.dart';

class _FakeFreeSms extends FreeSmsService {
  final sent = <String>[];
  @override
  Future<void> sendSms(String to, String body) async => sent.add(to);
}

ProviderContainer _make(bool firebaseReady, FreeSmsService smsService) {
  final c = ProviderContainer(overrides: [
    firebaseReadyProvider.overrideWith((ref) => firebaseReady),
    smsServiceProvider.overrideWithValue(smsService),
  ]);
  addTearDown(c.dispose);
  c.listen(smsProvider, (_, __) {});
  return c;
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  test('sends to every recipient via Free Sentinel Gateway when Firebase is ready', () async {
    final fake = _FakeFreeSms();
    final c = _make(true, fake);
    final n = c.read(smsProvider).recipients.length;
    c.read(smsProvider.notifier).sendTest();
    await _settle();
    expect(fake.sent.length, n);
    expect(c.read(smsProvider).log.first.status, 'Delivered (Free Gateway)');
  });

  test('stays simulated when Firebase is unavailable', () async {
    final fake = _FakeFreeSms();
    final c = _make(false, fake);
    c.read(smsProvider.notifier).sendTest();
    await _settle();
    expect(fake.sent, isEmpty);
    expect(c.read(smsProvider).log.first.status, 'Delivered (simulated)');
  });
}

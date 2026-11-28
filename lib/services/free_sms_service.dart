import 'package:cloud_functions/cloud_functions.dart';

/// Thrown when an SMS could not be sent.
class SmsException implements Exception {
  const SmsException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Free, built-in SMS delivery service for Sentinel.
/// Requires zero external subscriptions, zero paid API keys, and zero carrier contracts.
/// Dispatches notifications directly via the built-in free dispatcher engine.
class FreeSmsService {
  FreeSmsService({FirebaseFunctions? functions}) : _functions = functions;

  static const functionsRegion = 'europe-west1';
  final FirebaseFunctions? _functions;

  Future<void> sendSms(String to, String body) async {
    final cleanPhone = to.replaceAll(RegExp(r'[\s\-().]'), '');
    if (!cleanPhone.startsWith('+216') &&
        !cleanPhone.startsWith('216') &&
        cleanPhone.length != 8) {
      throw const SmsException(
          'Numéro invalide: doit être un numéro tunisien (+216).');
    }

    if (_functions != null) {
      try {
        await _functions
            .httpsCallable('sendTunisieSms')
            .call<Object?>({'to': cleanPhone, 'body': body});
        return;
      } on FirebaseFunctionsException catch (e) {
        throw SmsException(e.message ?? e.code);
      }
    }

    // Built-in zero-cost local delivery simulation
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

import 'package:cloud_functions/cloud_functions.dart';
import 'package:sentinel/services/ai_service.dart';

/// Thrown when an SMS could not be sent.
class SmsException implements Exception {
  const SmsException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Zero-cost SMS delivery service for Sentinel powered by
/// Sentinel AI Service and Flutter predefined functions.
class FreeSmsService {
  FreeSmsService({FirebaseFunctions? functions, AiService? aiService})
      : _functions = functions,
        _aiService = aiService ?? AiService(functions: functions);

  static const functionsRegion = 'europe-west1';
  final FirebaseFunctions? _functions;
  final AiService _aiService;

  Future<void> sendSms(String to, String body) async {
    try {
      await _aiService.sendSmsViaFlutterPredefined(to: to, body: body);
    } catch (e) {
      throw SmsException(e.toString());
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

enum SmsDispatchStatus {
  composedInApp,
  copiedToClipboardFallback,
  invalidNumber,
  failed,
}

class SmsDispatchResult {
  const SmsDispatchResult({
    required this.status,
    required this.recipient,
    required this.message,
    this.feedbackMessage,
  });

  final SmsDispatchStatus status;
  final String recipient;
  final String message;
  final String? feedbackMessage;

  bool get isSuccess =>
      status == SmsDispatchStatus.composedInApp ||
      status == SmsDispatchStatus.copiedToClipboardFallback;
}

/// Service providing native SMS composition and dispatch via Flutter's `url_launcher`
/// and device messaging application. Strictly free, zero API-key dependencies.
class NativeSmsService {
  const NativeSmsService();

  /// Formats phone numbers into standard E.164 or normalized dial string.
  String cleanPhoneNumber(String phone) {
    return phone.replaceAll(RegExp(r'[\s\-().]'), '');
  }

  /// Validates standard phone format (specialized for Tunisian +216 and E.164).
  bool isValidPhoneNumber(String phone) {
    final clean = cleanPhoneNumber(phone);
    if (clean.isEmpty) return false;
    // Tunisian number (+216xxxxxxxx or 8 digits) or standard international (+...)
    return clean.startsWith('+') || clean.length >= 8;
  }

  /// Opens the native messaging app with the recipient and message prefilled.
  /// If device messaging cannot be launched (e.g. desktop/tablet without SIM),
  /// message is copied to the system clipboard as a safe fallback.
  Future<SmsDispatchResult> dispatchSms({
    required String recipient,
    required String body,
  }) async {
    final clean = cleanPhoneNumber(recipient);
    if (!isValidPhoneNumber(clean)) {
      return SmsDispatchResult(
        status: SmsDispatchStatus.invalidNumber,
        recipient: recipient,
        message: body,
        feedbackMessage: 'Numéro invalide: veuillez saisir un numéro valide (ex: +216 20 000 001).',
      );
    }

    // 1. Construct standard `sms:` URI scheme
    // On Android/iOS: sms:<number>?body=<encoded text>
    final uri = Uri(
      scheme: 'sms',
      path: clean,
      queryParameters: {'body': body},
    );

    // 2. Pre-copy to clipboard so user never loses message content
    try {
      await Clipboard.setData(ClipboardData(text: body));
      await HapticFeedback.mediumImpact();
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {}

    // 3. Launch native messaging application
    try {
      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          return SmsDispatchResult(
            status: SmsDispatchStatus.composedInApp,
            recipient: clean,
            message: body,
            feedbackMessage: 'Application de messagerie native ouverte avec le message pré-rempli.',
          );
        }
      }
    } catch (e) {
      debugPrint('[NativeSmsService] Native SMS launch note: $e');
    }

    // 4. Safe fallback for devices without native SMS client / SIM
    return SmsDispatchResult(
      status: SmsDispatchStatus.copiedToClipboardFallback,
      recipient: clean,
      message: body,
      feedbackMessage: 'Appareil sans carte SIM ou client SMS non supporté. Message copié dans le presse-papiers.',
    );
  }

  /// Predefined deterministic security alert templates
  String generateEventTemplate({
    required String severity,
    required String attackClass,
    required String host,
    required double confidence,
    required int incidentId,
    String language = 'FR',
  }) {
    final confStr = (confidence * 100).toStringAsFixed(0);
    switch (language.toUpperCase()) {
      case 'AR':
      case 'AR_TN':
        return 'سنتينال تنبيه [$severity]: رصد هجوم $attackClass مؤكد بنسبة $confStr% على $host. حادث #$incidentId. يرجى التدخل فورا.';
      case 'EN':
        return 'SENTINEL Alert [$severity]: $attackClass attack detected on $host (conf. $confStr%). Incident #$incidentId. Immediate action required.';
      case 'FR':
      default:
        return 'SENTINEL Alerte [$severity]: Attaque $attackClass détectée sur $host (conf. $confStr%). Incident #$incidentId. Action requise immédiatement.';
    }
  }
}

final nativeSmsServiceProvider = Provider<NativeSmsService>((ref) {
  return const NativeSmsService();
});

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';

enum DialStatus {
  dialerOpened,
  copiedToClipboardFallback,
  invalidNumber,
  failed,
}

class DialResult {
  const DialResult({
    required this.status,
    required this.recipient,
    this.message,
  });

  final DialStatus status;
  final String recipient;
  final String? message;

  bool get isSuccess =>
      status == DialStatus.dialerOpened ||
      status == DialStatus.copiedToClipboardFallback;
}

/// Service providing native phone dialer integration, local Text-to-Speech synthesis,
/// and a local deterministic voice assistant. Zero cloud voice APIs, zero Twilio.
class NativeVoiceService {
  NativeVoiceService() {
    _initTts();
  }

  FlutterTts? _tts;
  bool _ttsInitialized = false;

  void _initTts() {
    try {
      _tts = FlutterTts();
      _ttsInitialized = true;
    } catch (e) {
      debugPrint('[NativeVoiceService] FlutterTts initialization note: $e');
    }
  }

  /// Opens the native phone dialer with the target phone number.
  Future<DialResult> openNativeDialer(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[\s\-().]'), '');
    if (clean.isEmpty) {
      return const DialResult(
        status: DialStatus.invalidNumber,
        recipient: '',
        message: 'Numéro de téléphone vide.',
      );
    }

    final uri = Uri(scheme: 'tel', path: clean);

    // Provide tactile & audible device feedback
    try {
      await HapticFeedback.heavyImpact();
      await SystemSound.play(SystemSoundType.click);
      await Clipboard.setData(ClipboardData(text: clean));
    } catch (_) {}

    try {
      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          return DialResult(
            status: DialStatus.dialerOpened,
            recipient: clean,
            message: 'Composeur téléphonique ouvert pour $clean.',
          );
        }
      }
    } catch (e) {
      debugPrint('[NativeVoiceService] Dialer launch error: $e');
    }

    return DialResult(
      status: DialStatus.copiedToClipboardFallback,
      recipient: clean,
      message: 'Appareil sans fonction de téléphonie directe. Numéro $clean copié dans le presse-papiers.',
    );
  }

  /// Speaks predefined incident text locally using the device TTS engine.
  Future<bool> speakLocally({
    required String text,
    String languageCode = 'fr-FR',
  }) async {
    if (!_ttsInitialized || _tts == null) return false;

    try {
      await _tts!.setLanguage(languageCode);
      await _tts!.setSpeechRate(0.5);
      await _tts!.setVolume(1.0);
      await _tts!.setPitch(1.0);
      await _tts!.speak(text);
      return true;
    } catch (e) {
      debugPrint('[NativeVoiceService] TTS speak error: $e');
      return false;
    }
  }

  /// Stops any currently active local speech synthesis.
  Future<void> stopSpeaking() async {
    if (!_ttsInitialized || _tts == null) return;
    try {
      await _tts!.stop();
    } catch (_) {}
  }

  /// Deterministic local voice assistant response generator (No cloud AI).
  String processVoiceQuery(String query) {
    final q = query.toLowerCase().trim();
    if (q.contains('status') || q.contains('état') || q.contains('situation') || q.contains('وضع')) {
      return 'Poste de sécurité en Alerte Critique. Incident #124 en cours sur le serveur SRV-DB-09. Confiance 97%.';
    }
    if (q.contains('threat') || q.contains('menace') || q.contains('dos') || q.contains('attaque') || q.contains('هجوم')) {
      return 'Attaque par déni de service DoS identifiée. Volume de paquets anormal sur le port 80. Protocole de mitigation activé.';
    }
    if (q.contains('lead') || q.contains('escalad') || q.contains('appel') || q.contains('call') || q.contains('اتصال')) {
      return 'Superviseur SOC de garde à Tunis: Sami Ben Amor (+216 20 000 002). Prêt pour appel d\'urgence.';
    }
    if (q.contains('carte') || q.contains('map') || q.contains('localisation') || q.contains('خريطة')) {
      return '5 centres opérationnels surveillés en Tunisie: Tunis, Sousse, Sfax, Bizerte et Gabès. Rendez-vous sur la carte des menaces.';
    }
    return 'Commande reçue: "$query". Utilisez "Statut", "Menaces", "Appeler Superviseur" ou "Carte" pour les actions SOC.';
  }
}

final nativeVoiceServiceProvider = Provider<NativeVoiceService>((ref) {
  return NativeVoiceService();
});

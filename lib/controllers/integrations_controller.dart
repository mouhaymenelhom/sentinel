import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/integration.dart';

/// Connect / disconnect state of external services.
/// Auto-disposed: not persisted.
class IntegrationsController extends AutoDisposeNotifier<List<Integration>> {
  @override
  List<Integration> build() => const [
        Integration(
            id: 'fastapi',
            name: 'FastAPI backend',
            description: 'Prediction + validation endpoints serving the trained model.',
            icon: Icons.api,
            color: AppColors.success,
            showsApiUrl: true),
        Integration(
            id: 'sms',
            name: 'Local SMS Gateway (Free)',
            description: 'Built-in zero-cost SMS dispatcher & device intent for +216 numbers.',
            icon: Icons.sms_outlined,
            color: AppColors.primary,
            connected: true),
        Integration(
            id: 'voice',
            name: 'Sentinel AI Voice Agent (Free)',
            description: 'Free built-in speech engine in French & Tunisian Arabic.',
            icon: Icons.record_voice_over_outlined,
            color: AppColors.cyan,
            connected: true),
        Integration(
            id: 'sip',
            name: 'Native Device Dialer (Free)',
            description: 'Zero-cost emergency dialing for +216 contacts without paid SIP trunks.',
            icon: Icons.settings_phone_outlined,
            color: AppColors.info,
            connected: true),
        Integration(
            id: 'siem',
            name: 'SIEM (Splunk / Elastic)',
            description: 'Forward detections as events.',
            icon: Icons.storage_outlined,
            color: AppColors.purple),
        Integration(
            id: 'chat',
            name: 'Slack / Teams',
            description: 'Post incidents to a SOC channel.',
            icon: Icons.forum_outlined,
            color: AppColors.warning),
        Integration(
            id: 'email',
            name: 'Email (SMTP)',
            description: 'Daily digests and PDF reports.',
            icon: Icons.mail_outline,
            color: AppColors.textSecondary),
      ];

  void setConnected(String id, bool connected) => state = [
        for (final i in state) i.id == id ? i.copyWith(connected: connected) : i,
      ];
}

final integrationsProvider =
    NotifierProvider.autoDispose<IntegrationsController, List<Integration>>(
        IntegrationsController.new);

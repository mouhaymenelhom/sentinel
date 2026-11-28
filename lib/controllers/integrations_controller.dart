import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/integration.dart';

/// Connect / disconnect state of services.
/// Auto-disposed: not persisted.
class IntegrationsController extends AutoDisposeNotifier<List<Integration>> {
  @override
  List<Integration> build() => const [
        Integration(
            id: 'firebase',
            name: 'Firebase Cloud Platform',
            description: 'Authentication, Firestore realtime database, and Firebase Cloud Functions.',
            icon: Icons.local_fire_department_outlined,
            color: AppColors.warning,
            connected: true),
        Integration(
            id: 'ai_service',
            name: 'Sentinel AI Service',
            description: 'Automated threat triage, contextual multi-language alert generation, and voice synthesis.',
            icon: Icons.smart_toy_outlined,
            color: AppColors.cyan,
            connected: true),
        Integration(
            id: 'sms',
            name: 'Native SMS Dispatcher',
            description: 'Predefined Flutter platform intent for zero-cost SMS dispatch to Tunisian (+216) numbers.',
            icon: Icons.sms_outlined,
            color: AppColors.primary,
            connected: true),
        Integration(
            id: 'voice',
            name: 'Native Telephony & Dialer',
            description: 'Predefined Flutter telephony intent & in-app interactive incident voice briefing.',
            icon: Icons.phone_in_talk_outlined,
            color: AppColors.success,
            connected: true),
        Integration(
            id: 'siem',
            name: 'SIEM Forwarder',
            description: 'Forward classified threat telemetry directly to enterprise SIEM sinks.',
            icon: Icons.storage_outlined,
            color: AppColors.purple),
        Integration(
            id: 'fcm',
            name: 'Firebase Cloud Messaging',
            description: 'Instant SOC on-call mobile push notifications via Firebase.',
            icon: Icons.notifications_active_outlined,
            color: AppColors.info,
            connected: true),
      ];

  void setConnected(String id, bool connected) => state = [
        for (final i in state) i.id == id ? i.copyWith(connected: connected) : i,
      ];
}

final integrationsProvider =
    NotifierProvider.autoDispose<IntegrationsController, List<Integration>>(
        IntegrationsController.new);

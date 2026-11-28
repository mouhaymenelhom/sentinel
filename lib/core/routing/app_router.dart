import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:sentinel/views/communications/communications_center_view.dart';
import 'package:sentinel/views/dashboard/dashboard_view.dart';
import 'package:sentinel/views/history/history_view.dart';
import 'package:sentinel/views/iam/iam_view.dart';
import 'package:sentinel/views/integrations/integrations_view.dart';
import 'package:sentinel/views/model_performance/model_performance_view.dart';
import 'package:sentinel/views/network_analysis/network_analysis_view.dart';
import 'package:sentinel/views/settings/settings_view.dart';
import 'package:sentinel/views/shell/app_shell.dart';
import 'package:sentinel/views/sms/sms_view.dart';
import 'package:sentinel/views/threat_explorer/threat_explorer_view.dart';
import 'package:sentinel/views/threat_map/threat_map_view.dart';
import 'package:sentinel/views/users/users_view.dart';
import 'package:sentinel/views/voice/voice_view.dart';

Page<void> _page(GoRouterState s, Widget w) =>
    NoTransitionPage(key: s.pageKey, child: w);

GoRoute _route(String path, Widget view) =>
    GoRoute(path: path, pageBuilder: (c, s) => _page(s, view));

final appRouter = GoRouter(
  initialLocation: '/dashboard',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(path: '/', redirect: (_, __) => '/dashboard'),
        GoRoute(
          path: '/dashboard',
          pageBuilder: (c, s) => _page(s, const DashboardView()),
        ),
        _route('/network-analysis', const NetworkAnalysisView()),
        _route('/threat-explorer', const ThreatExplorerView()),
        _route('/map', const ThreatMapView()),
        _route('/history', const HistoryView()),
        _route('/model-performance', const ModelPerformanceView()),
        _route('/communications', const CommunicationsCenterView()),
        _route('/sms', const SmsView()),
        _route('/voice', const VoiceView()),
        _route('/iam', const IamView()),
        _route('/users', const UsersView()),
        _route('/integrations', const IntegrationsView()),
        _route('/settings', const SettingsView()),
      ],
    ),
  ],
);

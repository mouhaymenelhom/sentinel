import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/models/app_settings.dart';

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setApiUrl(String url) => state = state.copyWith(apiUrl: url.trim());
  void setConfidenceThreshold(double v) =>
      state = state.copyWith(confidenceThreshold: v);
  void setDailyDigest(bool v) => state = state.copyWith(dailyDigest: v);
  void setCompactTables(bool v) => state = state.copyWith(compactTables: v);
}

final settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

final apiUrlProvider =
    Provider<String>((ref) => ref.watch(settingsProvider.select((s) => s.apiUrl)));

/// Minimum confidence for a prediction to show in the Threat Explorer.
final thresholdProvider = Provider<double>(
    (ref) => ref.watch(settingsProvider.select((s) => s.confidenceThreshold)));

/// Detection and preference settings edited on the Settings screen.
class AppSettings {
  const AppSettings({
    this.apiUrl = 'http://127.0.0.1:8000',
    this.confidenceThreshold = 0.5,
    this.dailyDigest = true,
    this.compactTables = false,
  });

  static const minThreshold = 0.5;
  static const maxThreshold = 0.99;

  final String apiUrl;

  /// Minimum confidence for a prediction to show in the Threat Explorer.
  final double confidenceThreshold;
  final bool dailyDigest;
  final bool compactTables;

  AppSettings copyWith({
    String? apiUrl,
    double? confidenceThreshold,
    bool? dailyDigest,
    bool? compactTables,
  }) =>
      AppSettings(
        apiUrl: apiUrl ?? this.apiUrl,
        confidenceThreshold: confidenceThreshold ?? this.confidenceThreshold,
        dailyDigest: dailyDigest ?? this.dailyDigest,
        compactTables: compactTables ?? this.compactTables,
      );
}

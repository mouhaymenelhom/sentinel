/// Detection and preference settings edited on the Settings screen.
class AppSettings {
  const AppSettings({
    this.confidenceThreshold = 0.5,
    this.dailyDigest = true,
    this.compactTables = false,
  });

  static const minThreshold = 0.5;
  static const maxThreshold = 0.99;

  /// Minimum confidence for a prediction to show in the Threat Explorer.
  final double confidenceThreshold;
  final bool dailyDigest;
  final bool compactTables;

  AppSettings copyWith({
    double? confidenceThreshold,
    bool? dailyDigest,
    bool? compactTables,
  }) =>
      AppSettings(
        confidenceThreshold: confidenceThreshold ?? this.confidenceThreshold,
        dailyDigest: dailyDigest ?? this.dailyDigest,
        compactTables: compactTables ?? this.compactTables,
      );
}

import 'package:flutter/widgets.dart';

class KpiStat {
  const KpiStat(this.label, this.value, [this.color]);
  final String label;
  final String value;

  /// Null = default text colour.
  final Color? color;
}

class KpiMetric {
  const KpiMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.sub,
    this.subColor,
    this.valueColor,
    this.stats = const [],
  });
  final String label, value;
  final String? sub;
  final Color? subColor, valueColor;
  final IconData icon;
  final Color accent;
  final List<KpiStat> stats;
}

class Incident {
  const Incident(this.id, this.title, this.host, this.severity, this.score);
  final String id, title, host, severity;
  final int score;
}

class DetectionModule {
  const DetectionModule(this.name, this.status, this.value, this.caption, this.color);
  final String name, status, caption;
  final double value;
  final Color color;
}

class AttackVector {
  const AttackVector(this.name, this.count, this.color);
  final String name;
  final int count;
  final Color color;
}

/// 24h alert counts per severity, plotted as three lines.
class AlertTrends {
  const AlertTrends({
    required this.critical,
    required this.high,
    required this.medium,
    required this.xLabels,
  });
  final List<double> critical, high, medium;

  /// x index -> axis label.
  final Map<int, String> xLabels;
}

/// Alert-age x triage-stage queue counts.
class TriageMatrixData {
  const TriageMatrixData(this.rows);
  final List<(String, List<int>)> rows;

  /// Largest value in each stage column (used to scale cell intensity).
  List<int> get columnMax => [
        for (var c = 0; c < rows.first.$2.length; c++)
          rows.map((r) => r.$2[c]).reduce((a, b) => a > b ? a : b)
      ];
}

class PostureAction {
  const PostureAction({
    required this.prefix,
    this.highlight,
    this.suffix = '',
    required this.button,
    required this.color,
    this.filled = false,
  });
  final String prefix, suffix, button;

  /// Emphasised fragment between [prefix] and [suffix] (e.g. a host).
  final String? highlight;
  final Color color;
  final bool filled;
}

class PostureData {
  const PostureData({
    required this.score,
    required this.hardenedPct,
    required this.pendingPatchesPct,
    required this.exposedPortsPct,
    required this.actions,
  });
  final int score;
  final int hardenedPct, pendingPatchesPct, exposedPortsPct;
  final List<PostureAction> actions;
}

/// Everything the Dashboard renders (illustrative mock data).
class DashboardData {
  const DashboardData({
    required this.kpis,
    required this.trends,
    required this.triage,
    required this.posture,
    required this.incidents,
    required this.modules,
    required this.vectors,
  });
  final List<KpiMetric> kpis;
  final AlertTrends trends;
  final TriageMatrixData triage;
  final PostureData posture;
  final List<Incident> incidents;
  final List<DetectionModule> modules;
  final List<AttackVector> vectors;
}

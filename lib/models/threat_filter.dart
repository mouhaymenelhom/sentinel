import 'package:sentinel/models/connection_record.dart';

/// Filters applied on the Threat Explorer.
class ThreatFilter {
  const ThreatFilter({
    this.classes = const {...attackClasses},
    this.protocol,
    this.query = '',
    this.shown = pageSize,
  });

  static const pageSize = 30;
  static const pageStep = 50;

  final Set<String> classes;
  final String? protocol;
  final String query;

  /// How many rows are currently revealed ("Show 50 more").
  final int shown;

  ThreatFilter copyWith({
    Set<String>? classes,
    Object? protocol = _keep,
    String? query,
    int? shown,
  }) =>
      ThreatFilter(
        classes: classes ?? this.classes,
        protocol: identical(protocol, _keep) ? this.protocol : protocol as String?,
        query: query ?? this.query,
        shown: shown ?? this.shown,
      );

  static const _keep = Object();

  bool accepts(ConnectionRecord r, double minConfidence) {
    if (!r.isAttack || r.score < minConfidence) return false;
    if (!classes.contains(r.predicted)) return false;
    if (protocol != null && r.protocol != protocol) return false;
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty &&
        !'${r.id} ${r.service} ${r.flag} ${r.protocol}'.toLowerCase().contains(q)) {
      return false;
    }
    return true;
  }
}

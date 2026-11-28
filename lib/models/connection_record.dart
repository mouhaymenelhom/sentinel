import 'package:sentinel/models/nsl_kdd.dart';

const attackClasses = ['DoS', 'Probe', 'R2L', 'U2R'];
const allClasses = ['Normal', ...attackClasses];

const classDescriptions = {
  'DoS': 'Denial of service: flood of half-open or rejected connections.',
  'Probe': 'Reconnaissance: port / host scanning across many services.',
  'R2L': 'Remote-to-local: unauthorised remote access, e.g. password guessing.',
  'U2R': 'User-to-root: privilege escalation (root shell, su attempts).',
  'Normal': 'Traffic consistent with legitimate behaviour.',
};

/// Raw features shown in the connection detail sheet.
const connectionDetailFeatures = [
  'duration', 'count', 'srv_count', 'serror_rate', 'rerror_rate',
  'diff_srv_rate', 'same_srv_rate', 'num_failed_logins', 'logged_in',
  'root_shell', 'su_attempted', 'is_guest_login',
];

/// One classified network connection (a row of an NSL-KDD CSV).
class ConnectionRecord {
  const ConnectionRecord({
    required this.id,
    required this.protocol,
    required this.service,
    required this.flag,
    required this.srcBytes,
    required this.dstBytes,
    required this.predicted,
    required this.score,
    required this.raw,
    this.actual,
  });

  final int id;
  final String protocol, service, flag;
  final int srcBytes, dstBytes;

  /// Normal | DoS | Probe | R2L | U2R
  final String predicted;

  /// Confidence in [predicted], 0..1.
  final double score;

  /// Ground-truth class when the CSV carries the NSL-KDD label column.
  final String? actual;

  /// The 41+ raw feature cells, in NSL-KDD column order.
  final List<String> raw;

  bool get isAttack => predicted != 'Normal';

  /// Raw cell for an NSL-KDD feature name (e.g. `serror_rate`).
  String feature(String name) => raw[nslKddIndex[name]!];

  /// True when the file's ground-truth label disagrees with the prediction
  /// on the Normal/Attack question.
  bool get disagreesWithLabel => actual != null && (actual == 'Normal') == isAttack;
}

Map<String, int> countByClass(Iterable<ConnectionRecord> records) {
  final m = {for (final c in allClasses) c: 0};
  for (final r in records) {
    m[r.predicted] = (m[r.predicted] ?? 0) + 1;
  }
  return m;
}

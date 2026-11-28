import 'dart:math';

import 'package:sentinel/models/connection_record.dart';
import 'package:sentinel/models/nsl_kdd.dart';

/// Contract for any classifier backend. The UI only depends on this; swap
/// [RuleBasedPredictionService] for an HTTP client calling FastAPI `/predict`.
abstract class PredictionService {
  Future<List<ConnectionRecord>> predict(List<List<String>> rows);
}

/// Deterministic rule-based STAND-IN so the UI is demoable offline.
/// It is NOT a trained model - do not report its output as model results.
class RuleBasedPredictionService implements PredictionService {
  @override
  Future<List<ConnectionRecord>> predict(List<List<String>> rows) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return [for (var i = 0; i < rows.length; i++) _classify(i + 1, rows[i])];
  }

  ConnectionRecord _classify(int id, List<String> r) {
    double n(String c) => double.tryParse(r[nslKddIndex[c]!]) ?? 0;

    String cls = 'Normal';
    double score;
    if (n('root_shell') >= 1 || n('su_attempted') >= 1 || n('num_shells') >= 1) {
      cls = 'U2R';
      score = 0.82;
    } else if (n('num_failed_logins') >= 1 ||
        (n('is_guest_login') >= 1 && n('hot') >= 1)) {
      cls = 'R2L';
      score = 0.78 + min(0.15, n('num_failed_logins') * 0.03);
    } else if (n('serror_rate') >= 0.8 && n('count') >= 100) {
      cls = 'DoS';
      score = 0.7 + 0.3 * n('serror_rate').clamp(0, 1);
    } else if (n('diff_srv_rate') >= 0.5 ||
        (n('rerror_rate') >= 0.8 && n('count') >= 10)) {
      cls = 'Probe';
      score = 0.65 + 0.3 * max(n('diff_srv_rate'), n('rerror_rate')).clamp(0, 1);
    } else {
      final risk = max(n('serror_rate'), max(n('rerror_rate'), n('diff_srv_rate')));
      score = 0.97 - 0.3 * risk.clamp(0, 1);
    }

    String? actual;
    if (r.length > 41 && r[41].isNotEmpty) {
      actual = nslKddLabelToClass[r[41].toLowerCase().replaceAll('.', '')];
    }

    return ConnectionRecord(
      id: id,
      protocol: r[1],
      service: r[2],
      flag: r[3],
      srcBytes: double.tryParse(r[4])?.toInt() ?? 0,
      dstBytes: double.tryParse(r[5])?.toInt() ?? 0,
      predicted: cls,
      score: score.clamp(0.0, 0.99).toDouble(),
      actual: actual,
      raw: r,
    );
  }
}

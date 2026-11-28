import 'package:sentinel/models/connection_record.dart';
import 'package:sentinel/models/nsl_kdd.dart';
import 'package:sentinel/services/traffic_classification_service.dart';

/// Contract for the network traffic classifier backend.
abstract class PredictionService {
  Future<List<ConnectionRecord>> predict(List<List<String>> rows);
}

/// Integrated AI Classifier implementing:
/// - Model 1: Logistic Regression (L2 C=100, 121 preprocessed features)
/// - Model 2: Tree Ensemble Multiclass Classifier
/// - Rule-Based Behavioral Engine
class IntegratedAiPredictionService implements PredictionService {
  IntegratedAiPredictionService({TrafficClassificationService? classifier})
      : _classifier = classifier ?? TrafficClassificationService();

  final TrafficClassificationService _classifier;

  @override
  Future<List<ConnectionRecord>> predict(List<List<String>> rows) async {
    // Non-blocking processing
    await Future<void>.delayed(const Duration(milliseconds: 150));

    final records = <ConnectionRecord>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final flow = _classifier.classifyFlow(id: i + 1, rawRow: r);

      String? actual;
      if (r.length > 41 && r[41].isNotEmpty) {
        actual = nslKddLabelToClass[r[41].toLowerCase().replaceAll('.', '')];
      }

      records.add(ConnectionRecord(
        id: i + 1,
        protocol: flow.protocol,
        service: flow.service,
        flag: flow.flag,
        srcBytes: flow.srcBytes,
        dstBytes: flow.dstBytes,
        predicted: flow.category == TrafficCategory.benign ? 'Normal' : flow.attackType,
        score: flow.confidence,
        actual: actual,
        raw: r,
      ));
    }

    return records;
  }
}

/// Legacy alias to maintain full compatibility across existing providers.
typedef RuleBasedPredictionService = IntegratedAiPredictionService;

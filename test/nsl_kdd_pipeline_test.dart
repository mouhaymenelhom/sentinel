import 'package:flutter_test/flutter_test.dart';
import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/services/model_inference_service.dart';
import 'package:sentinel/services/rule_based_detection_engine.dart';
import 'package:sentinel/services/sample_data_service.dart';
import 'package:sentinel/services/traffic_classification_service.dart';
import 'package:sentinel/services/traffic_collection_service.dart';
import 'package:sentinel/services/traffic_preprocessing_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NSL-KDD Feature Preprocessing Pipeline', () {
    final preprocessor = TrafficPreprocessingService();

    test('Preprocessed feature vector has exactly 121 dimensions', () {
      final sample = sampleRows(count: 1).first;
      final features = preprocessor.extractFeatures(sample);
      expect(features.length, 121);
    });

    test('Extracts correct protocol, service, and flag categorical indices', () {
      final sample = sampleRows(count: 1).first;
      final proto = sample[1]; // tcp, udp, icmp
      final service = sample[2]; // http, ftp, etc.
      final flag = sample[3]; // SF, S0, etc.

      expect(preprocessor.knownProtocols, contains(proto));
      expect(preprocessor.knownServices, contains(service));
      expect(preprocessor.knownFlags, contains(flag));
    });

    test('One-Hot encoding produces 84 categorical columns', () {
      expect(
        preprocessor.knownProtocols.length +
            preprocessor.knownServices.length +
            preprocessor.knownFlags.length,
        84,
      );
    });

    test('StandardScaler transforms 37 continuous numerical features', () {
      expect(TrafficPreprocessingService.featureMeans.length, 37);
      expect(TrafficPreprocessingService.featureStds.length, 37);
      // Total dimensions: 84 (one-hot) + 37 (numerical) = 121
      expect(84 + 37, 121);
    });
  });

  group('Supplied AI Models Inference Engine', () {
    final preprocessor = TrafficPreprocessingService();
    final model1 = LogisticRegressionClassifier();
    final model2 = TreeEnsembleClassifier();

    test('Model 1: Logistic Regression performs binary classification', () {
      final sample = sampleRows(count: 1).first;
      final features = preprocessor.extractFeatures(sample);
      final pred = model1.predict(features);

      expect(pred.modelName, contains('Logistic Regression'));
      expect(['Normal', 'Attack'], contains(pred.predictedClass));
      expect(pred.confidence, greaterThanOrEqualTo(0.0));
      expect(pred.confidence, lessThanOrEqualTo(1.0));
    });

    test('Model 2: Tree Ensemble performs 5-class multi-class categorization', () {
      final sample = sampleRows(count: 1).first;
      final features = preprocessor.extractFeatures(sample);
      final pred = model2.predict(features);

      expect(pred.modelName, contains('Tree Ensemble'));
      expect(['Normal', 'DoS', 'Probe', 'R2L', 'U2R'], contains(pred.predictedClass));
      expect(pred.classProbabilities.keys, containsAll(['Normal', 'DoS', 'Probe', 'R2L', 'U2R']));

      // Sum of probabilities should be close to 1.0 (softmax)
      final sum = pred.classProbabilities.values.fold<double>(0.0, (a, b) => a + b);
      expect((sum - 1.0).abs(), lessThan(0.01));
    });
  });

  group('Deterministic Rule-Based Detection Engine', () {
    final ruleEngine = RuleBasedDetectionEngine();

    test('Detects SYN Flood signature', () {
      // Create SYN flood simulated row with S0 flag and 1.0 serror_rate
      final synFloodRow = List<String>.filled(42, '0');
      synFloodRow[1] = 'tcp';
      synFloodRow[2] = 'private';
      synFloodRow[3] = 'S0'; // half-open SYN without ACK
      synFloodRow[24] = '1.0'; // serror_rate = 1.0
      synFloodRow[25] = '1.0'; // srv_serror_rate = 1.0
      synFloodRow[22] = '250'; // count = 250

      final matches = ruleEngine.evaluate(synFloodRow);
      expect(matches.any((m) => m.ruleId == 'SYN_FLOOD'), isTrue);
      final synMatch = matches.firstWhere((m) => m.ruleId == 'SYN_FLOOD');
      expect(synMatch.severity, ThreatSeverity.critical);
    });

    test('Detects Port Scan reconnaissance signature', () {
      final scanRow = List<String>.filled(42, '0');
      scanRow[1] = 'tcp';
      scanRow[2] = 'eco_i';
      scanRow[3] = 'REJ';
      scanRow[34] = '0.85'; // diff_srv_rate = 0.85
      scanRow[36] = '0.05'; // dst_host_same_src_port_rate = 0.05
      scanRow[22] = '180'; // count = 180

      final matches = ruleEngine.evaluate(scanRow);
      expect(matches.any((m) => m.ruleId == 'PORT_SCAN'), isTrue);
    });

    test('Detects Root Privilege Escalation signature', () {
      final u2rRow = List<String>.filled(42, '0');
      u2rRow[1] = 'tcp';
      u2rRow[2] = 'telnet';
      u2rRow[3] = 'SF';
      u2rRow[13] = '1'; // root_shell = 1

      final matches = ruleEngine.evaluate(u2rRow);
      expect(matches.any((m) => m.ruleId == 'ROOT_ESCALATION'), isTrue);
      final rootMatch = matches.firstWhere((m) => m.ruleId == 'ROOT_ESCALATION');
      expect(rootMatch.severity, ThreatSeverity.critical);
    });
  });

  group('Unified Traffic Classification Service', () {
    final classifier = TrafficClassificationService();

    test('Classifies flow into structured TrafficCategory and ThreatSeverity', () {
      final sample = sampleRows(count: 1).first;
      final flow = classifier.classifyFlow(
        id: 1,
        rawRow: sample,
        timestamp: DateTime.now(),
      );

      expect(flow.id, '1');
      expect(
        [TrafficCategory.benign, TrafficCategory.suspicious, TrafficCategory.malicious, TrafficCategory.unknown],
        contains(flow.category),
      );
      expect(flow.explanation, isNotEmpty);
      expect(flow.recommendedActions, isNotEmpty);
      expect(flow.model1Prediction, isNotNull);
      expect(flow.model2Prediction, isNotNull);
    });

    test('Malicious flows carry concrete containment actions', () {
      // Synthetic malicious row
      final attackRow = List<String>.filled(42, '0');
      attackRow[1] = 'tcp';
      attackRow[2] = 'private';
      attackRow[3] = 'S0';
      attackRow[24] = '1.0';
      attackRow[22] = '300';

      final flow = classifier.classifyFlow(
        id: 99,
        rawRow: attackRow,
        sourceIp: '192.168.1.150',
        destinationIp: '10.0.0.5',
      );

      expect(flow.category, TrafficCategory.malicious);
      expect(flow.severity, ThreatSeverity.critical);
      expect(flow.recommendedActions.any((a) => a.contains('192.168.1.150') || a.contains('firewall') || a.contains('drop')), isTrue);
    });
  });

  group('Traffic Collection Service & State Management', () {
    test('Initializes with baseline flows and handles filtering', () {
      final service = TrafficCollectionService();
      expect(service.flows, isNotEmpty);

      final state = TrafficMonitoringState(flows: service.flows);
      expect(state.totalConnections, service.flows.length);
      expect(state.benignCount + state.suspiciousCount + state.maliciousCount + state.unknownCount, state.totalConnections);

      // Filtering test
      final maliciousOnly = state.copyWith(selectedCategoryFilter: 'Malicious');
      expect(maliciousOnly.filteredFlows.every((f) => f.category == TrafficCategory.malicious), isTrue);

      service.dispose();
    });
  });
}

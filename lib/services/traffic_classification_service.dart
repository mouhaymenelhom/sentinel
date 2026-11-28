import 'dart:math';

import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/models/nsl_kdd.dart';
import 'package:sentinel/services/local_geoip_service.dart';
import 'package:sentinel/services/model_inference_service.dart';
import 'package:sentinel/services/rule_based_detection_engine.dart';
import 'package:sentinel/services/traffic_preprocessing_service.dart';

/// Central detection combiner that integrates Model 1 (Logistic Regression),
/// Model 2 (Tree Ensemble Classifier), and the deterministic Rule-Based Engine
/// to produce a unified, explainable security classification.
class TrafficClassificationService {
  TrafficClassificationService({
    TrafficPreprocessingService? preprocessor,
    LogisticRegressionClassifier? model1,
    TreeEnsembleClassifier? model2,
    RuleBasedDetectionEngine? ruleEngine,
  })  : _preprocessor = preprocessor ?? TrafficPreprocessingService(),
        _model1 = model1 ?? LogisticRegressionClassifier(),
        _model2 = model2 ?? TreeEnsembleClassifier(),
        _ruleEngine = ruleEngine ?? const RuleBasedDetectionEngine();

  final TrafficPreprocessingService _preprocessor;
  final LogisticRegressionClassifier _model1;
  final TreeEnsembleClassifier _model2;
  final RuleBasedDetectionEngine _ruleEngine;

  /// Classifies a raw NSL-KDD telemetry record or network flow row.
  NetworkFlow classifyFlow({
    required int id,
    required List<String> rawRow,
    String? sourceIp,
    String? destinationIp,
    int? sourcePort,
    int? destinationPort,
    DateTime? timestamp,
  }) {
    // 1. Basic telemetry extraction & validation
    if (rawRow.length < 41) {
      return NetworkFlow(
        id: 'FL-$id',
        sourceIp: sourceIp ?? '192.168.1.10',
        destinationIp: destinationIp ?? '192.168.1.1',
        sourcePort: sourcePort ?? 49152,
        destinationPort: destinationPort ?? 80,
        protocol: rawRow.isNotEmpty ? rawRow[1] : 'unknown',
        service: rawRow.length > 2 ? rawRow[2] : 'unknown',
        flag: rawRow.length > 3 ? rawRow[3] : 'OTH',
        srcBytes: 0,
        dstBytes: 0,
        duration: 0.0,
        timestamp: timestamp ?? DateTime.now(),
        category: TrafficCategory.unknown,
        severity: ThreatSeverity.informational,
        attackType: 'Unknown',
        confidence: 0.0,
        detectionSource: 'Validation Layer',
        explanation: 'Malformed network flow: telemetry record contains fewer than 41 features.',
        recommendedActions: const ['Discard malformed packet', 'Verify telemetry tap health'],
        rawNslKdd: rawRow,
      );
    }

    double n(String col) => double.tryParse(rawRow[nslKddIndex[col]!]) ?? 0.0;

    final duration = n('duration');
    final protocol = rawRow[1].toLowerCase().trim();
    final service = rawRow[2].toLowerCase().trim();
    final flag = rawRow[3].toUpperCase().trim();
    final srcBytes = n('src_bytes').toInt();
    final dstBytes = n('dst_bytes').toInt();

    final serrorRate = n('serror_rate');
    final rerrorRate = n('rerror_rate');
    final diffSrvRate = n('diff_srv_rate');
    final sameSrvRate = n('same_srv_rate');
    final count = n('count').toInt();
    final numFailedLogins = n('num_failed_logins').toInt();
    final rootShell = n('root_shell').toInt();
    final suAttempted = n('su_attempted').toInt();
    final isGuestLogin = n('is_guest_login').toInt();
    final hot = n('hot').toInt();
    final wrongFragment = n('wrong_fragment').toInt();

    // 2. Preprocessing & Model 1 inference (Logistic Regression)
    ModelPrediction? m1Prediction;
    try {
      final vector121 = _preprocessor.preprocessRow(rawRow);
      m1Prediction = _model1.predict(vector121);
    } catch (_) {}

    // 3. Model 2 inference (Tree Ensemble Multiclass)
    final m2Prediction = _model2.predict(rawRow);

    // 4. Rule-Based Engine evaluation
    final ruleMatches = _ruleEngine.evaluate(
      protocol: protocol,
      service: service,
      flag: flag,
      srcBytes: srcBytes,
      dstBytes: dstBytes,
      duration: duration,
      serrorRate: serrorRate,
      rerrorRate: rerrorRate,
      diffSrvRate: diffSrvRate,
      sameSrvRate: sameSrvRate,
      count: count,
      numFailedLogins: numFailedLogins,
      rootShell: rootShell,
      suAttempted: suAttempted,
      isGuestLogin: isGuestLogin,
      hot: hot,
      wrongFragment: wrongFragment,
    );

    // 5. Decision Combining Engine
    final m1IsAttack = m1Prediction != null && m1Prediction.predictedClass == 'Attack';
    final m2IsAttack = m2Prediction.predictedClass != 'Normal';
    final hasRules = ruleMatches.isNotEmpty;
    final hasCriticalRule = ruleMatches.any((r) => r.severity == ThreatSeverity.critical);
    final hasHighRule = ruleMatches.any((r) => r.severity == ThreatSeverity.high);

    TrafficCategory category;
    ThreatSeverity severity;
    String attackType = 'Normal';
    double confidence;
    String detectionSource;
    final explanations = <String>[];
    final recommendations = <String>[];

    if (!m1IsAttack && !m2IsAttack && !hasRules) {
      // Unanimous Benign
      category = TrafficCategory.benign;
      severity = ThreatSeverity.informational;
      attackType = 'Normal';
      confidence = max(m1Prediction?.confidence ?? 0.90, m2Prediction.confidence);
      detectionSource = 'Model 1 & 2 Consensus (Normal)';
      explanations.add('Traffic verified benign: standard protocol negotiation (${flag}) with low error rates.');
      recommendations.add('Permit connection without restriction.');
    } else if (hasCriticalRule || (m1IsAttack && m2IsAttack && m2Prediction.confidence >= 0.70)) {
      // Confirmed Malicious
      category = TrafficCategory.malicious;
      attackType = m2IsAttack ? m2Prediction.predictedClass : (hasCriticalRule ? 'DoS' : 'Attack');

      // Severity allocation
      if (rootShell >= 1 || suAttempted >= 1 || attackType == 'U2R') {
        severity = ThreatSeverity.critical;
        attackType = 'U2R';
        recommendations.add('Revoke root privileges and terminate active shell.');
        recommendations.add('Initiate host memory dump on target endpoint.');
      } else if (serrorRate >= 0.8 && count >= 100 || attackType == 'DoS') {
        severity = ThreatSeverity.critical;
        attackType = 'DoS';
        recommendations.add('Enable perimeter ingress SYN-rate limiting.');
        recommendations.add('Isolate affected target service port.');
      } else if (attackType == 'R2L') {
        severity = ThreatSeverity.high;
        recommendations.add('Block source subnet and force credential reset.');
      } else {
        severity = ThreatSeverity.high;
        recommendations.add('Quarantine offending source IP address.');
      }

      confidence = max(m1Prediction?.confidence ?? 0.80, m2Prediction.confidence);
      detectionSource = hasRules && m1IsAttack && m2IsAttack
          ? 'Combined Engine (Models 1 & 2 + Heuristic Rules)'
          : (m1IsAttack && m2IsAttack ? 'AI Models Ensemble' : 'Rule-Based Engine');

      if (m1Prediction != null) {
        explanations.add('Model 1 (Logistic Regression): Flagged as Attack (${(m1Prediction.confidence * 100).toStringAsFixed(0)}%).');
      }
      explanations.add('Model 2 (Tree Ensemble): Identified $attackType signature with ${(m2Prediction.confidence * 100).toStringAsFixed(0)}% confidence.');
      for (final r in ruleMatches) {
        explanations.add('Rule [${r.ruleId}]: ${r.name} - ${r.rationale}');
      }
    } else {
      // Suspicious (Model disagreement or behavioral rule trigger)
      category = TrafficCategory.suspicious;
      attackType = m2IsAttack ? m2Prediction.predictedClass : (diffSrvRate > 0.4 ? 'Probe' : 'Suspicious');
      severity = (hasHighRule || diffSrvRate >= 0.6) ? ThreatSeverity.medium : ThreatSeverity.low;
      confidence = (m1Prediction?.confidence ?? 0.60) * 0.5 + m2Prediction.confidence * 0.5;
      detectionSource = hasRules ? 'Heuristic Rules + Partial Model Flag' : 'Model Disagreement / Borderline Confidence';

      explanations.add('Unusual traffic anomaly detected: elevated error metrics or model divergence.');
      if (m1Prediction != null) {
        explanations.add('Model 1: ${m1Prediction.predictedClass} (${(m1Prediction.confidence * 100).toStringAsFixed(0)}%).');
      }
      explanations.add('Model 2: ${m2Prediction.predictedClass} (${(m2Prediction.confidence * 100).toStringAsFixed(0)}%).');
      for (final r in ruleMatches) {
        explanations.add('Rule Trigger: ${r.name}');
      }
      recommendations.add('Increase telemetry sampling rate for this host.');
      recommendations.add('Monitor subsequent connection attempts for escalation.');
    }

    // Default synthetic IPs/ports if not provided (for demonstration flows)
    final src = sourceIp ?? _generateIp(id, true, category);
    final dst = destinationIp ?? '192.168.10.${(id % 24) + 1}';
    final sPort = sourcePort ?? (1024 + (id * 17) % 64000);
    final dPort = destinationPort ?? _portForService(service);

    // 6. Geographic Enrichment (Strictly isolated from threat classification)
    final geoRecord = LocalGeoIpService.instance.resolve(src);

    return NetworkFlow(
      id: 'FL-${id.toString().padLeft(5, '0')}',
      sourceIp: src,
      destinationIp: dst,
      sourcePort: sPort,
      destinationPort: dPort,
      protocol: protocol.toUpperCase(),
      service: service,
      flag: flag,
      srcBytes: srcBytes,
      dstBytes: dstBytes,
      duration: duration,
      timestamp: timestamp ?? DateTime.now().subtract(Duration(seconds: (id % 300))),
      category: category,
      severity: severity,
      attackType: attackType,
      confidence: confidence.clamp(0.0, 0.99),
      detectionSource: detectionSource,
      explanation: explanations.join(' '),
      recommendedActions: recommendations,
      model1Prediction: m1Prediction,
      model2Prediction: m2Prediction,
      ruleMatches: ruleMatches,
      rawNslKdd: rawRow,
      geoLocation: geoRecord,
    );
  }

  static String _generateIp(int id, bool isSource, [TrafficCategory category = TrafficCategory.benign]) {
    if (!isSource) {
      return '192.168.10.${(id % 30) + 1}';
    }

    // For benign traffic, mostly internal subnet flows
    if (category == TrafficCategory.benign) {
      if (id % 4 == 0) {
        return '196.203.42.${(id % 200) + 1}'; // Public Tunisia Telecom
      }
      return '10.0.${(id * 3) % 254}.${(id % 250) + 1}'; // Internal RFC 1918
    }

    // For malicious/suspicious attacks, rotate authentic global public prefixes
    // along with occasional private IPs (representing internal lateral movement)
    final publicPrefixes = [
      '185.220.101', // Germany (Tor Exit / Hosting)
      '140.82.112',  // United States
      '220.181.38',  // China
      '95.173.136',  // Russia
      '196.203.50',  // Tunisia (National origin)
      '51.15.42',    // France (Cloud infrastructure)
      '185.107.56',  // Netherlands
      '177.18.204',  // Brazil
      '133.242.18',  // Japan
      '175.112.44',  // South Korea
      '151.101.65',  // United Kingdom
      '194.44.112',  // Ukraine
      '10.24.8',     // Internal Private lateral movement (non-geolocatable test)
      '172.16.4',    // Internal Private lateral movement
    ];

    final prefix = publicPrefixes[id % publicPrefixes.length];
    final hostOctet = (id * 7 % 250) + 1;
    return '$prefix.$hostOctet';
  }

  static int _portForService(String srv) {
    switch (srv) {
      case 'http': return 80;
      case 'http_443': return 443;
      case 'smtp': return 25;
      case 'domain_u':
      case 'domain': return 53;
      case 'ftp':
      case 'ftp_data': return 21;
      case 'ssh': return 22;
      case 'telnet': return 23;
      case 'finger': return 79;
      case 'pop_3': return 110;
      case 'imap4': return 143;
      default: return 8080;
    }
  }
}

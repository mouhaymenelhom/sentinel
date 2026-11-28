import 'package:flutter/material.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/geo_threat.dart';

enum TrafficCategory {
  benign,
  suspicious,
  malicious,
  unknown;

  String get label {
    switch (this) {
      case TrafficCategory.benign:
        return 'Benign';
      case TrafficCategory.suspicious:
        return 'Suspicious';
      case TrafficCategory.malicious:
        return 'Malicious';
      case TrafficCategory.unknown:
        return 'Unknown';
    }
  }

  Color get color {
    switch (this) {
      case TrafficCategory.benign:
        return AppColors.success;
      case TrafficCategory.suspicious:
        return AppColors.warning;
      case TrafficCategory.malicious:
        return AppColors.danger;
      case TrafficCategory.unknown:
        return AppColors.textMuted;
    }
  }
}

enum ThreatSeverity {
  informational,
  low,
  medium,
  high,
  critical;

  String get label {
    switch (this) {
      case ThreatSeverity.informational:
        return 'Informational';
      case ThreatSeverity.low:
        return 'Low';
      case ThreatSeverity.medium:
        return 'Medium';
      case ThreatSeverity.high:
        return 'High';
      case ThreatSeverity.critical:
        return 'Critical';
    }
  }

  Color get color {
    switch (this) {
      case ThreatSeverity.informational:
        return AppColors.info;
      case ThreatSeverity.low:
        return AppColors.cyan;
      case ThreatSeverity.medium:
        return AppColors.warning;
      case ThreatSeverity.high:
        return const Color(0xFFF97316); // Orange
      case ThreatSeverity.critical:
        return AppColors.danger;
    }
  }
}

class ModelPrediction {
  const ModelPrediction({
    required this.modelName,
    required this.predictedClass,
    required this.confidence,
    required this.details,
    this.classProbabilities = const {},
  });

  final String modelName;
  final String predictedClass; // 'Normal', 'Attack', 'DoS', 'Probe', etc.
  final double confidence;
  final String details;
  final Map<String, double> classProbabilities;
}

class RuleMatch {
  const RuleMatch({
    required this.ruleId,
    required this.name,
    required this.severity,
    required this.rationale,
  });

  final String ruleId;
  final String name;
  final ThreatSeverity severity;
  final String rationale;
}

class NetworkFlow {
  const NetworkFlow({
    required this.id,
    required this.sourceIp,
    required this.destinationIp,
    required this.sourcePort,
    required this.destinationPort,
    required this.protocol,
    required this.service,
    required this.flag,
    required this.srcBytes,
    required this.dstBytes,
    required this.duration,
    required this.timestamp,
    required this.category,
    required this.severity,
    required this.attackType,
    required this.confidence,
    required this.detectionSource,
    required this.explanation,
    required this.recommendedActions,
    this.model1Prediction,
    this.model2Prediction,
    this.ruleMatches = const [],
    this.rawNslKdd = const [],
    this.geoLocation,
  });

  final String id;
  final String sourceIp;
  final String destinationIp;
  final int sourcePort;
  final int destinationPort;
  final String protocol;
  final String service;
  final String flag;
  final int srcBytes;
  final int dstBytes;
  final double duration;
  final DateTime timestamp;

  final TrafficCategory category;
  final ThreatSeverity severity;
  final String attackType; // 'Normal', 'DoS', 'Probe', 'R2L', 'U2R', 'Unknown'
  final double confidence;
  final String detectionSource;
  final String explanation;
  final List<String> recommendedActions;

  final ModelPrediction? model1Prediction; // Logistic Regression (Binary)
  final ModelPrediction? model2Prediction; // Tree Ensemble (Multiclass)
  final List<RuleMatch> ruleMatches;
  final List<String> rawNslKdd;
  final GeoLocationRecord? geoLocation;

  int get totalBytes => srcBytes + dstBytes;
  bool get isMaliciousOrSuspicious =>
      category == TrafficCategory.malicious || category == TrafficCategory.suspicious;
  String get explainableReason => explanation;
}

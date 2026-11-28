import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/services/sample_data_service.dart';
import 'package:sentinel/services/traffic_classification_service.dart';

class TrafficMonitoringState {
  const TrafficMonitoringState({
    required this.flows,
    this.isLive = false,
    this.selectedCategoryFilter = 'All',
    this.selectedSeverityFilter = 'All',
    this.searchQuery = '',
    this.sortBy = 'timestamp_desc',
  });

  final List<NetworkFlow> flows;
  final bool isLive;
  final String selectedCategoryFilter;
  final String selectedSeverityFilter;
  final String searchQuery;
  final String sortBy;

  int get totalConnections => flows.length;
  int get benignCount => flows.where((f) => f.category == TrafficCategory.benign).length;
  int get suspiciousCount => flows.where((f) => f.category == TrafficCategory.suspicious).length;
  int get maliciousCount => flows.where((f) => f.category == TrafficCategory.malicious).length;
  int get unknownCount => flows.where((f) => f.category == TrafficCategory.unknown).length;

  int get criticalAlerts => flows.where((f) => f.severity == ThreatSeverity.critical).length;
  int get highAlerts => flows.where((f) => f.severity == ThreatSeverity.high).length;
  int get mediumAlerts => flows.where((f) => f.severity == ThreatSeverity.medium).length;
  int get lowAlerts => flows.where((f) => f.severity == ThreatSeverity.low).length;

  int get activeThreatsCount => maliciousCount + suspiciousCount;

  int get model1AttackDetections =>
      flows.where((f) => f.model1Prediction?.predictedClass == 'Attack').length;
  int get model2AttackDetections =>
      flows.where((f) => f.model2Prediction != null && f.model2Prediction!.predictedClass != 'Normal').length;
  int get ruleTriggersCount => flows.where((f) => f.ruleMatches.isNotEmpty).length;

  List<NetworkFlow> get threatsList =>
      flows.where((f) => f.isMaliciousOrSuspicious).toList();

  List<NetworkFlow> get filteredFlows {
    var list = flows.where((f) {
      final matchesCategory = selectedCategoryFilter == 'All' ||
          f.category.label.toLowerCase() == selectedCategoryFilter.toLowerCase();
      final matchesSeverity = selectedSeverityFilter == 'All' ||
          f.severity.label.toLowerCase() == selectedSeverityFilter.toLowerCase();
      final q = searchQuery.toLowerCase().trim();
      final matchesSearch = q.isEmpty ||
          f.sourceIp.contains(q) ||
          f.destinationIp.contains(q) ||
          f.protocol.toLowerCase().contains(q) ||
          f.service.toLowerCase().contains(q) ||
          f.attackType.toLowerCase().contains(q);
      return matchesCategory && matchesSeverity && matchesSearch;
    }).toList();

    switch (sortBy) {
      case 'timestamp_asc':
        list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        break;
      case 'bytes_desc':
        list.sort((a, b) => b.totalBytes.compareTo(a.totalBytes));
        break;
      case 'confidence_desc':
        list.sort((a, b) => b.confidence.compareTo(a.confidence));
        break;
      case 'timestamp_desc':
      default:
        list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        break;
    }

    return list;
  }

  TrafficMonitoringState copyWith({
    List<NetworkFlow>? flows,
    bool? isLive,
    String? selectedCategoryFilter,
    String? selectedSeverityFilter,
    String? searchQuery,
    String? sortBy,
  }) {
    return TrafficMonitoringState(
      flows: flows ?? this.flows,
      isLive: isLive ?? this.isLive,
      selectedCategoryFilter: selectedCategoryFilter ?? this.selectedCategoryFilter,
      selectedSeverityFilter: selectedSeverityFilter ?? this.selectedSeverityFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Service that manages live network telemetry collection, batch ingestion,
/// and periodic telemetry polling for the Sentinel IDS platform.
class TrafficCollectionService extends ChangeNotifier {
  TrafficCollectionService({TrafficClassificationService? classifier})
      : _classifier = classifier ?? TrafficClassificationService() {
    _initDefaultTraffic();
  }

  final TrafficClassificationService _classifier;
  final List<NetworkFlow> _flows = [];
  Timer? _liveTimer;
  bool _isLive = false;
  int _counter = 0;

  List<NetworkFlow> get flows => List.unmodifiable(_flows);
  bool get isLive => _isLive;

  void _initDefaultTraffic() {
    // Populate initial baseline buffer using authentic NSL-KDD telemetry rows
    final samples = sampleRows(count: 85);
    final now = DateTime.now();
    for (var i = 0; i < samples.length; i++) {
      _counter++;
      final flow = _classifier.classifyFlow(
        id: _counter,
        rawRow: samples[i],
        timestamp: now.subtract(Duration(seconds: (samples.length - i) * 8)),
      );
      _flows.add(flow);
    }
    notifyListeners();
  }

  void ingestBatch(List<List<String>> rows) {
    final now = DateTime.now();
    for (var i = 0; i < rows.length; i++) {
      _counter++;
      final flow = _classifier.classifyFlow(
        id: _counter,
        rawRow: rows[i],
        timestamp: now.subtract(Duration(seconds: (rows.length - i) * 2)),
      );
      _flows.insert(0, flow);
    }
    // Limit buffer to recent 2000 flows
    if (_flows.length > 2000) {
      _flows.removeRange(2000, _flows.length);
    }
    notifyListeners();
  }

  void startLiveMonitoring() {
    if (_isLive) return;
    _isLive = true;
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      _generateLivePacket();
    });
    notifyListeners();
  }

  void stopLiveMonitoring() {
    _isLive = false;
    _liveTimer?.cancel();
    _liveTimer = null;
    notifyListeners();
  }

  void toggleLiveMonitoring() {
    if (_isLive) {
      stopLiveMonitoring();
    } else {
      startLiveMonitoring();
    }
  }

  void _generateLivePacket() {
    final rng = Random();
    final sample = sampleRows(count: 1).first;
    _counter++;

    // Realistic source IP generation (mix of global public origins and internal private subnets)
    const publicSources = [
      '185.220.101.5',  // Germany (Frankfurt)
      '140.82.112.4',   // United States (Ashburn / SF)
      '220.181.38.148', // China (Beijing)
      '95.173.136.22',  // Russia (Moscow)
      '196.203.50.84',  // Tunisia (Tunis Gateway)
      '51.15.42.19',    // France (Paris Cloud)
      '185.107.56.9',   // Netherlands (Amsterdam)
      '177.18.204.12',  // Brazil (São Paulo)
      '133.242.18.5',   // Japan (Tokyo)
      '151.101.65.14',  // United Kingdom (London)
      '10.24.8.19',     // Internal RFC 1918 (demonstrates lateral movement)
      '192.168.1.105',  // Internal subnet host
    ];
    final srcIp = rng.nextDouble() < 0.75
        ? publicSources[rng.nextInt(publicSources.length)]
        : '10.0.${rng.nextInt(254)}.${1 + rng.nextInt(250)}';
    final dstIp = '192.168.10.${1 + rng.nextInt(28)}';
    final sPort = 1024 + rng.nextInt(63000);

    final flow = _classifier.classifyFlow(
      id: _counter,
      rawRow: sample,
      sourceIp: srcIp,
      destinationIp: dstIp,
      sourcePort: sPort,
      timestamp: DateTime.now(),
    );

    _flows.insert(0, flow);
    if (_flows.length > 2000) {
      _flows.removeLast();
    }
    notifyListeners();
  }

  void clearTraffic() {
    _flows.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }
}

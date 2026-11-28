import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/services/traffic_classification_service.dart';
import 'package:sentinel/services/traffic_collection_service.dart';

/// Provider for the singleton traffic classification engine.
final trafficClassificationServiceProvider =
    Provider<TrafficClassificationService>((ref) => TrafficClassificationService());

/// Provider for the background traffic collection service.
final trafficCollectionServiceProvider =
    ChangeNotifierProvider<TrafficCollectionService>((ref) {
  final classifier = ref.watch(trafficClassificationServiceProvider);
  return TrafficCollectionService(classifier: classifier);
});

/// Riverpod controller providing reactive state management over network traffic flows.
class TrafficMonitoringController extends StateNotifier<TrafficMonitoringState> {
  TrafficMonitoringController(this._service)
      : super(TrafficMonitoringState(flows: _service.flows, isLive: _service.isLive)) {
    _service.addListener(_onServiceChanged);
  }

  final TrafficCollectionService _service;

  void _onServiceChanged() {
    state = state.copyWith(
      flows: _service.flows,
      isLive: _service.isLive,
    );
  }

  void toggleLive() => _service.toggleLiveMonitoring();
  void startLive() => _service.startLiveMonitoring();
  void stopLive() => _service.stopLiveMonitoring();

  void setCategoryFilter(String category) {
    state = state.copyWith(selectedCategoryFilter: category);
  }

  void setSeverityFilter(String severity) {
    state = state.copyWith(selectedSeverityFilter: severity);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSortBy(String sortBy) {
    state = state.copyWith(sortBy: sortBy);
  }

  void ingestBatch(List<List<String>> rows) {
    _service.ingestBatch(rows);
  }

  void clear() {
    _service.clearTraffic();
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    super.dispose();
  }
}

/// Main provider for monitoring real-time and ingested network traffic flows.
final trafficMonitoringProvider =
    StateNotifierProvider<TrafficMonitoringController, TrafficMonitoringState>((ref) {
  final service = ref.watch(trafficCollectionServiceProvider);
  return TrafficMonitoringController(service);
});

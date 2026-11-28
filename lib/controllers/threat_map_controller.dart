import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sentinel/controllers/traffic_monitoring_controller.dart';
import 'package:sentinel/models/geo_threat.dart';
import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/models/soc_location.dart';

class ThreatMapState {
  const ThreatMapState({
    required this.locations,
    required this.threatMarkers,
    required this.countryStats,
    this.activeLayer = 'All', // 'All', 'Attacks', 'SOC'
    this.selectedSeverityFilter = 'All',
    this.selectedAttackFilter = 'All',
    this.selectedCountryFilter = 'All',
    this.selectedTimeFilter = 'all', // '1h', '6h', '24h', 'all'
    this.searchQuery = '',
    this.selectedLocation,
    this.selectedThreatMarker,
    this.userLocation,
    this.isLocating = false,
    this.locationError,
    this.showBenign = false,
    this.uniqueMaliciousSourceIps = 0,
    this.uniqueSuspiciousSourceIps = 0,
    this.internalPrivateThreatsCount = 0,
  });

  final List<SocLocation> locations;
  final List<GeographicalThreatMarker> threatMarkers;
  final List<CountryThreatStat> countryStats;
  final String activeLayer;
  final String selectedSeverityFilter;
  final String selectedAttackFilter;
  final String selectedCountryFilter;
  final String selectedTimeFilter;
  final String searchQuery;
  final SocLocation? selectedLocation;
  final GeographicalThreatMarker? selectedThreatMarker;
  final LatLng? userLocation;
  final bool isLocating;
  final String? locationError;
  final bool showBenign;
  final int uniqueMaliciousSourceIps;
  final int uniqueSuspiciousSourceIps;
  final int internalPrivateThreatsCount;

  int get totalGeolocatedAttacks =>
      threatMarkers.fold<int>(0, (sum, m) => sum + m.eventCount);

  /// Filtered SOC locations based on search and layer
  List<SocLocation> get visibleLocations {
    if (activeLayer == 'Attacks') return const [];
    return locations.where((loc) {
      final q = searchQuery.toLowerCase().trim();
      final matchesQuery = q.isEmpty ||
          loc.name.toLowerCase().contains(q) ||
          loc.city.toLowerCase().contains(q) ||
          loc.ipRange.contains(q);
      return matchesQuery;
    }).toList();
  }

  /// Filtered attack threat markers based on severity, attack class, country, time, and search
  List<GeographicalThreatMarker> get visibleThreatMarkers {
    if (activeLayer == 'SOC') return const [];

    return threatMarkers.where((m) {
      // Severity filter
      if (selectedSeverityFilter != 'All' &&
          m.highestSeverity.label.toLowerCase() !=
              selectedSeverityFilter.toLowerCase()) {
        return false;
      }

      // Attack filter
      if (selectedAttackFilter != 'All' &&
          !m.dominantAttackType
              .toLowerCase()
              .contains(selectedAttackFilter.toLowerCase())) {
        return false;
      }

      // Country filter
      if (selectedCountryFilter != 'All' &&
          m.geoLocation.country?.toLowerCase() !=
              selectedCountryFilter.toLowerCase()) {
        return false;
      }

      // Time range filter
      final now = DateTime.now();
      if (selectedTimeFilter == '1h' &&
          now.difference(m.lastSeen).inHours > 1) {
        return false;
      }
      if (selectedTimeFilter == '6h' &&
          now.difference(m.lastSeen).inHours > 6) {
        return false;
      }
      if (selectedTimeFilter == '24h' &&
          now.difference(m.lastSeen).inHours > 24) {
        return false;
      }

      // Search query
      final q = searchQuery.toLowerCase().trim();
      if (q.isNotEmpty) {
        final matches = m.sourceIp.contains(q) ||
            (m.geoLocation.country?.toLowerCase().contains(q) ?? false) ||
            (m.geoLocation.city?.toLowerCase().contains(q) ?? false) ||
            m.dominantAttackType.toLowerCase().contains(q) ||
            m.protocols.any((p) => p.toLowerCase().contains(q));
        if (!matches) return false;
      }

      return true;
    }).toList();
  }

  ThreatMapState copyWith({
    List<SocLocation>? locations,
    List<GeographicalThreatMarker>? threatMarkers,
    List<CountryThreatStat>? countryStats,
    String? activeLayer,
    String? selectedSeverityFilter,
    String? selectedAttackFilter,
    String? selectedCountryFilter,
    String? selectedTimeFilter,
    String? searchQuery,
    SocLocation? selectedLocation,
    bool clearSelectedLocation = false,
    GeographicalThreatMarker? selectedThreatMarker,
    bool clearSelectedThreatMarker = false,
    LatLng? userLocation,
    bool? isLocating,
    String? locationError,
    bool clearLocationError = false,
    bool? showBenign,
    int? uniqueMaliciousSourceIps,
    int? uniqueSuspiciousSourceIps,
    int? internalPrivateThreatsCount,
  }) {
    return ThreatMapState(
      locations: locations ?? this.locations,
      threatMarkers: threatMarkers ?? this.threatMarkers,
      countryStats: countryStats ?? this.countryStats,
      activeLayer: activeLayer ?? this.activeLayer,
      selectedSeverityFilter:
          selectedSeverityFilter ?? this.selectedSeverityFilter,
      selectedAttackFilter: selectedAttackFilter ?? this.selectedAttackFilter,
      selectedCountryFilter:
          selectedCountryFilter ?? this.selectedCountryFilter,
      selectedTimeFilter: selectedTimeFilter ?? this.selectedTimeFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedLocation: clearSelectedLocation
          ? null
          : (selectedLocation ?? this.selectedLocation),
      selectedThreatMarker: clearSelectedThreatMarker
          ? null
          : (selectedThreatMarker ?? this.selectedThreatMarker),
      userLocation: userLocation ?? this.userLocation,
      isLocating: isLocating ?? this.isLocating,
      locationError: clearLocationError
          ? null
          : (locationError ?? this.locationError),
      showBenign: showBenign ?? this.showBenign,
      uniqueMaliciousSourceIps:
          uniqueMaliciousSourceIps ?? this.uniqueMaliciousSourceIps,
      uniqueSuspiciousSourceIps:
          uniqueSuspiciousSourceIps ?? this.uniqueSuspiciousSourceIps,
      internalPrivateThreatsCount:
          internalPrivateThreatsCount ?? this.internalPrivateThreatsCount,
    );
  }
}

class ThreatMapController extends AutoDisposeNotifier<ThreatMapState> {
  static const _defaultLocations = [
    SocLocation(
      id: 'tunis-central',
      name: 'Tunis Central SOC & Primary Gateway',
      city: 'Tunis',
      latitude: 36.8065,
      longitude: 10.1815,
      severity: 'Critical',
      serverCount: 64,
      activeIncidents: 2,
      onCallEngineer: 'Sami Ben Amor',
      phone: '+216 20 000 001',
      ipRange: '192.168.10.0/24',
      details:
          'Active DoS attack on SRV-DB-09 (confidence 97%). Ingress rate-limiting recommended.',
    ),
    SocLocation(
      id: 'sousse-dc',
      name: 'Sousse Regional Data Center',
      city: 'Sousse',
      latitude: 35.8256,
      longitude: 10.6084,
      severity: 'Warning',
      serverCount: 38,
      activeIncidents: 1,
      onCallEngineer: 'Leila Trabelsi',
      phone: '+216 98 000 002',
      ipRange: '192.168.20.0/24',
      details:
          'Reconnaissance probe detected against EDGE-GW-02 (confidence 84%). Subnet monitored.',
    ),
    SocLocation(
      id: 'sfax-hub',
      name: 'Sfax Security Hub & Edge Node',
      city: 'Sfax',
      latitude: 34.7406,
      longitude: 10.7603,
      severity: 'Normal',
      serverCount: 42,
      activeIncidents: 0,
      onCallEngineer: 'Inès Khemir',
      phone: '+216 22 000 003',
      ipRange: '192.168.30.0/24',
      details:
          'Nominal telemetry. Zero security incidents reported in the last 24 hours.',
    ),
    SocLocation(
      id: 'bizerte-gw',
      name: 'Bizerte Naval & Maritime Gateway',
      city: 'Bizerte',
      latitude: 37.2746,
      longitude: 9.8739,
      severity: 'Normal',
      serverCount: 20,
      activeIncidents: 0,
      onCallEngineer: 'Tarek Mansour',
      phone: '+216 25 000 004',
      ipRange: '192.168.40.0/24',
      details:
          'All baseline security checks passed. Traffic encryption verified.',
    ),
    SocLocation(
      id: 'gabes-node',
      name: 'Gabès Industrial Edge Node',
      city: 'Gabès',
      latitude: 33.8815,
      longitude: 10.0982,
      severity: 'Warning',
      serverCount: 26,
      activeIncidents: 1,
      onCallEngineer: 'Youssef Gharbi',
      phone: '+216 50 000 005',
      ipRange: '192.168.50.0/24',
      details:
          'Unauthorized R2L login attempt observed on port 2222. Source IP quarantined.',
    ),
  ];

  @override
  ThreatMapState build() {
    final trafficState = ref.watch(trafficMonitoringProvider);
    return _computeStateFromFlows(trafficState.flows);
  }

  ThreatMapState _computeStateFromFlows(List<NetworkFlow> flows) {
    // 1. Group flows by source IP
    final ipFlowsMap = <String, List<NetworkFlow>>{};
    final maliciousIps = <String>{};
    final suspiciousIps = <String>{};
    var internalPrivateCount = 0;

    for (final flow in flows) {
      if (!flow.isMaliciousOrSuspicious && !(state.showBenign)) continue;

      if (flow.category == TrafficCategory.malicious) {
        maliciousIps.add(flow.sourceIp);
      } else if (flow.category == TrafficCategory.suspicious) {
        suspiciousIps.add(flow.sourceIp);
      }

      // Check if geolocatable
      final geo = flow.geoLocation;
      if (geo == null || !geo.hasCoordinates) {
        if (geo?.ipType == IpType.private || geo?.ipType == IpType.loopback) {
          internalPrivateCount++;
        }
        continue;
      }

      ipFlowsMap.putIfAbsent(flow.sourceIp, () => []).add(flow);
    }

    // 2. Build Geographical Threat Markers with cluster jitter
    final markers = <GeographicalThreatMarker>[];
    final coordCounts = <String, int>{};

    for (final entry in ipFlowsMap.entries) {
      final ip = entry.key;
      final ipFlows = entry.value;
      if (ipFlows.isEmpty) continue;

      final firstFlow = ipFlows.first;
      final rawGeo = firstFlow.geoLocation!;

      // Determine highest severity
      var highestSev = ThreatSeverity.informational;
      for (final f in ipFlows) {
        if (f.severity.index > highestSev.index) {
          highestSev = f.severity;
        }
      }

      // Determine dominant category & attack type
      final attackCounts = <String, int>{};
      for (final f in ipFlows) {
        attackCounts[f.attackType] = (attackCounts[f.attackType] ?? 0) + 1;
      }
      var dominantAttack = firstFlow.attackType;
      var maxCount = 0;
      for (final a in attackCounts.entries) {
        if (a.value > maxCount) {
          maxCount = a.value;
          dominantAttack = a.key;
        }
      }

      // Average confidence
      final avgConf = ipFlows.fold<double>(0.0, (s, f) => s + f.confidence) /
          ipFlows.length;

      // Coordinate jitter for overlapping locations
      final coordKey =
          '${rawGeo.latitude!.toStringAsFixed(2)}_${rawGeo.longitude!.toStringAsFixed(2)}';
      final duplicateIndex = coordCounts[coordKey] ?? 0;
      coordCounts[coordKey] = duplicateIndex + 1;

      double adjustedLat = rawGeo.latitude!;
      double adjustedLon = rawGeo.longitude!;
      if (duplicateIndex > 0) {
        final angle = (duplicateIndex * 137.5) * (pi / 180.0);
        final radius = 0.05 * sqrt(duplicateIndex);
        adjustedLat += radius * cos(angle);
        adjustedLon += radius * sin(angle);
      }

      final adjustedGeo = GeoLocationRecord(
        ip: rawGeo.ip,
        ipType: rawGeo.ipType,
        isResolved: rawGeo.isResolved,
        country: rawGeo.country,
        countryCode: rawGeo.countryCode,
        city: rawGeo.city,
        region: rawGeo.region,
        latitude: adjustedLat,
        longitude: adjustedLon,
        asn: rawGeo.asn,
        isp: rawGeo.isp,
        disclaimer: rawGeo.disclaimer,
      );

      final marker = GeographicalThreatMarker(
        sourceIp: ip,
        geoLocation: adjustedGeo,
        eventCount: ipFlows.length,
        highestSeverity: highestSev,
        dominantCategory: firstFlow.category,
        dominantAttackType: dominantAttack,
        firstSeen: ipFlows.map((f) => f.timestamp).reduce((a, b) => a.isBefore(b) ? a : b),
        lastSeen: ipFlows.map((f) => f.timestamp).reduce((a, b) => a.isAfter(b) ? a : b),
        associatedFlowIds: ipFlows.map((f) => f.id).toList(),
        protocols: ipFlows.map((f) => f.protocol).toSet(),
        targetIps: ipFlows.map((f) => f.destinationIp).toSet(),
        targetPorts: ipFlows.map((f) => f.destinationPort).toSet(),
        detectionMethods: ipFlows.map((f) => f.detectionSource).toSet(),
        averageConfidence: avgConf,
      );
      markers.add(marker);
    }

    // Sort markers by event count descending
    markers.sort((a, b) => b.eventCount.compareTo(a.eventCount));

    // 3. Aggregate Country Threat Statistics
    final countryMap = <String, List<GeographicalThreatMarker>>{};
    for (final m in markers) {
      final country = m.geoLocation.country ?? 'Unknown';
      countryMap.putIfAbsent(country, () => []).add(m);
    }

    final stats = <CountryThreatStat>[];
    for (final entry in countryMap.entries) {
      final cName = entry.key;
      final cMarkers = entry.value;
      final totalAttacks =
          cMarkers.fold<int>(0, (sum, m) => sum + m.eventCount);
      final uniqueIps = cMarkers.length;
      final criticalCount = cMarkers
          .where((m) => m.highestSeverity == ThreatSeverity.critical)
          .fold<int>(0, (sum, m) => sum + m.eventCount);

      // Dominant attack vector in this country
      final vecCounts = <String, int>{};
      for (final m in cMarkers) {
        vecCounts[m.dominantAttackType] =
            (vecCounts[m.dominantAttackType] ?? 0) + m.eventCount;
      }
      var topVec = 'Anomaly';
      var topC = 0;
      for (final v in vecCounts.entries) {
        if (v.value > topC) {
          topC = v.value;
          topVec = v.key;
        }
      }

      stats.add(CountryThreatStat(
        countryName: cName,
        countryCode: cMarkers.first.geoLocation.countryCode ?? 'XX',
        totalAttacks: totalAttacks,
        uniqueSourceIps: uniqueIps,
        criticalAlerts: criticalCount,
        dominantAttackType: topVec,
        latitude: cMarkers.first.geoLocation.latitude ?? 0.0,
        longitude: cMarkers.first.geoLocation.longitude ?? 0.0,
      ));
    }

    stats.sort((a, b) => b.totalAttacks.compareTo(a.totalAttacks));

    return ThreatMapState(
      locations: _defaultLocations,
      threatMarkers: markers,
      countryStats: stats,
      activeLayer: stateOrNull?.activeLayer ?? 'All',
      selectedSeverityFilter: stateOrNull?.selectedSeverityFilter ?? 'All',
      selectedAttackFilter: stateOrNull?.selectedAttackFilter ?? 'All',
      selectedCountryFilter: stateOrNull?.selectedCountryFilter ?? 'All',
      selectedTimeFilter: stateOrNull?.selectedTimeFilter ?? 'all',
      searchQuery: stateOrNull?.searchQuery ?? '',
      selectedLocation: stateOrNull?.selectedLocation,
      selectedThreatMarker: stateOrNull?.selectedThreatMarker,
      userLocation: stateOrNull?.userLocation,
      isLocating: stateOrNull?.isLocating ?? false,
      locationError: stateOrNull?.locationError,
      showBenign: stateOrNull?.showBenign ?? false,
      uniqueMaliciousSourceIps: maliciousIps.length,
      uniqueSuspiciousSourceIps: suspiciousIps.length,
      internalPrivateThreatsCount: internalPrivateCount,
    );
  }

  ThreatMapState? get stateOrNull {
    try {
      return state;
    } catch (_) {
      return null;
    }
  }

  void setActiveLayer(String layer) {
    state = state.copyWith(activeLayer: layer);
  }

  void setSeverityFilter(String severity) {
    state = state.copyWith(selectedSeverityFilter: severity);
  }

  void setAttackFilter(String attack) {
    state = state.copyWith(selectedAttackFilter: attack);
  }

  void setCountryFilter(String country) {
    state = state.copyWith(selectedCountryFilter: country);
  }

  void setTimeFilter(String time) {
    state = state.copyWith(selectedTimeFilter: time);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleShowBenign() {
    state = state.copyWith(showBenign: !state.showBenign);
    final trafficState = ref.read(trafficMonitoringProvider);
    state = _computeStateFromFlows(trafficState.flows);
  }

  void selectLocation(SocLocation? location) {
    if (location == null) {
      state = state.copyWith(clearSelectedLocation: true);
    } else {
      state = state.copyWith(
        selectedLocation: location,
        clearSelectedThreatMarker: true,
      );
    }
  }

  void selectThreatMarker(GeographicalThreatMarker? marker) {
    if (marker == null) {
      state = state.copyWith(clearSelectedThreatMarker: true);
    } else {
      state = state.copyWith(
        selectedThreatMarker: marker,
        clearSelectedLocation: true,
      );
    }
  }

  /// Obtains the user's current GPS position via native Geolocator.
  Future<void> locateUser() async {
    state = state.copyWith(isLocating: true, clearLocationError: true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          isLocating: false,
          locationError:
              'Location services are disabled on this device.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          state = state.copyWith(
            isLocating: false,
            locationError: 'Location permission was denied.',
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          isLocating: false,
          locationError:
              'Location permission is permanently denied. Please enable it in system settings.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );

      state = state.copyWith(
        isLocating: false,
        userLocation: LatLng(position.latitude, position.longitude),
      );
    } catch (e) {
      debugPrint('[ThreatMapController] Geolocation note: $e');
      state = state.copyWith(
        isLocating: false,
        locationError: 'Could not obtain current GPS position.',
      );
    }
  }

  /// Opens turn-by-turn route navigation in the user's installed navigation app.
  Future<bool> openNavigationHandoff(SocLocation location) async {
    final url = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${location.latitude},${location.longitude}');
    try {
      if (await canLaunchUrl(url)) {
        return await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[ThreatMapController] Maps handoff note: $e');
    }

    final geoUri = Uri.parse(
        'geo:${location.latitude},${location.longitude}?q=${Uri.encodeComponent(location.name)}');
    try {
      if (await canLaunchUrl(geoUri)) {
        return await launchUrl(geoUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}

    return false;
  }
}

final threatMapProvider =
    NotifierProvider.autoDispose<ThreatMapController, ThreatMapState>(
        ThreatMapController.new);

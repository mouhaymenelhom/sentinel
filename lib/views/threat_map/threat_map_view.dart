import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/controllers/threat_map_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/class_colors.dart';
import 'package:sentinel/models/geo_threat.dart';
import 'package:sentinel/models/soc_location.dart';
import 'package:sentinel/services/native_sms_service.dart';
import 'package:sentinel/services/native_voice_service.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class ThreatMapView extends ConsumerStatefulWidget {
  const ThreatMapView({super.key});

  @override
  ConsumerState<ThreatMapView> createState() => _ThreatMapViewState();
}

class _ThreatMapViewState extends ConsumerState<ThreatMapView>
    with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  static const _worldCenter = LatLng(30.0, 15.0);
  static const _tunisiaCenter = LatLng(35.5, 9.8);
  static const _defaultZoom = 2.8;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _mapController.dispose();
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 1);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 1);
  }

  void _resetWorld() {
    _mapController.move(_worldCenter, _defaultZoom);
  }

  void _focusTunisia() {
    _mapController.move(_tunisiaCenter, 6.8);
  }

  void _focusSocLocation(SocLocation loc) {
    ref.read(threatMapProvider.notifier).selectLocation(loc);
    _mapController.move(loc.coordinates, 12.0);
  }

  void _focusThreatMarker(GeographicalThreatMarker marker) {
    ref.read(threatMapProvider.notifier).selectThreatMarker(marker);
    _mapController.move(marker.coordinates, 7.5);
  }

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(threatMapProvider);
    final controller = ref.read(threatMapProvider.notifier);
    final voiceService = ref.read(nativeVoiceServiceProvider);
    final smsService = ref.read(nativeSmsServiceProvider);

    // Listen for GPS location updates
    ref.listen(threatMapProvider.select((s) => s.userLocation), (_, next) {
      if (next != null) {
        _mapController.move(next, 11.0);
      }
    });

    return PageScaffold(
      title: 'Geographical Threat Map & Intelligence',
      subtitle:
          'Estimated geographic origins of detected attacks, global threat distribution, and regional SOC monitoring.',
      actions: [
        FilledButton.icon(
          onPressed: () => context.go('/network-analysis'),
          icon: const Icon(LucideIcons.activity, size: 16),
          label: const Text('Live Network Telemetry'),
        ),
      ],
      children: [
        // Transparent Notice Bar
        const NoticeBar(
          'Geographical Threat Intelligence: Origin estimates are resolved locally via MaxMind GeoLite2 structures (zero API keys). '
          'Network origins reflect routing/proxy endpoints and should not be construed as confirmed physical attacker locations.',
        ),

        // Tab Selector (Interactive Map vs Threat Intelligence Analytics)
        TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(
              child: Row(
                children: [
                  const Icon(LucideIcons.map, size: 16),
                  const SizedBox(width: 8),
                  Text('Interactive Threat Map (${mapState.visibleThreatMarkers.length} attacks)'),
                ],
              ),
            ),
            Tab(
              child: Row(
                children: [
                  const Icon(LucideIcons.globe, size: 16),
                  const SizedBox(width: 8),
                  Text('Threat Intelligence Analytics (${mapState.countryStats.length} countries)'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        SizedBox(
          height: 880,
          child: TabBarView(
            controller: _tabController,
            children: [
              // TAB 1: INTERACTIVE MAP & THREAT ORIGINS
              _buildMapTab(context, mapState, controller, voiceService, smsService),

              // TAB 2: GEOGRAPHICAL THREAT ANALYTICS
              _buildAnalyticsTab(context, mapState, controller),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMapTab(
    BuildContext context,
    ThreatMapState mapState,
    ThreatMapController controller,
    NativeVoiceService voiceService,
    NativeSmsService smsService,
  ) {
    final visibleMarkers = mapState.visibleThreatMarkers;
    final visibleSocs = mapState.visibleLocations;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter & Layer Control Card
          SentinelCard(
            title: 'Map Layers, Threat Filtering & Search',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _searchCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Search IP, country, city, attack type (e.g. 185.220…, Germany, DoS)…',
                          prefixIcon: const Icon(LucideIcons.search, size: 16),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(LucideIcons.x, size: 16),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    controller.setSearchQuery('');
                                  },
                                )
                              : null,
                        ),
                        onChanged: controller.setSearchQuery,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        value: mapState.activeLayer,
                        isDense: true,
                        decoration: InputDecoration(
                          labelText: 'Map Layer',
                          labelStyle: mono(size: 11),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'All', child: Text('All Layers (Combined)')),
                          DropdownMenuItem(value: 'Attacks', child: Text('Attack Threat Origins Only')),
                          DropdownMenuItem(value: 'SOC', child: Text('SOC Facilities Only')),
                        ],
                        onChanged: (v) {
                          if (v != null) controller.setActiveLayer(v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Severity:', style: mono(size: 11, color: AppColors.textMuted)),
                    for (final s in ['All', 'Critical', 'High', 'Medium', 'Low'])
                      ChoiceChip(
                        label: Text(s, style: const TextStyle(fontSize: 11.5)),
                        selected: mapState.selectedSeverityFilter == s,
                        selectedColor: s == 'Critical'
                            ? const Color(0xFF991B1B)
                            : (s == 'High'
                                ? const Color(0xFFEF4444)
                                : (s == 'Medium' ? const Color(0xFFF97316) : AppColors.primary)),
                        onSelected: (selected) {
                          if (selected) controller.setSeverityFilter(s);
                        },
                      ),
                    const SizedBox(width: 10),
                    Text('Attack Class:', style: mono(size: 11, color: AppColors.textMuted)),
                    for (final a in ['All', 'DoS', 'Probe', 'R2L', 'U2R', 'Suspicious'])
                      ChoiceChip(
                        label: Text(a, style: const TextStyle(fontSize: 11.5)),
                        selected: mapState.selectedAttackFilter == a,
                        onSelected: (selected) {
                          if (selected) controller.setAttackFilter(a);
                        },
                      ),
                    const SizedBox(width: 10),
                    FilterChip(
                      label: const Text('Show Benign (Test)', style: TextStyle(fontSize: 11)),
                      selected: mapState.showBenign,
                      onSelected: (_) => controller.toggleShowBenign(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Interactive Map Container
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 540,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: const MapOptions(
                      initialCenter: _worldCenter,
                      initialZoom: _defaultZoom,
                      minZoom: 1.5,
                      maxZoom: 18.0,
                    ),
                    children: [
                      // OpenStreetMap standard tile layer
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.sentinel.app',
                      ),

                      // Markers Layer (Attacks + SOC)
                      MarkerLayer(
                        markers: [
                          // 1. Attack Threat Markers
                          for (final marker in visibleMarkers)
                            Marker(
                              point: marker.coordinates,
                              width: 50,
                              height: 50,
                              child: GestureDetector(
                                onTap: () => _focusThreatMarker(marker),
                                child: _AttackThreatMarkerWidget(
                                  marker: marker,
                                  isSelected: mapState.selectedThreatMarker?.sourceIp == marker.sourceIp,
                                ),
                              ),
                            ),

                          // 2. SOC Infrastructure Markers
                          for (final loc in visibleSocs)
                            Marker(
                              point: loc.coordinates,
                              width: 48,
                              height: 48,
                              child: GestureDetector(
                                onTap: () => _focusSocLocation(loc),
                                child: _SocMarkerWidget(
                                  location: loc,
                                  isSelected: mapState.selectedLocation?.id == loc.id,
                                ),
                              ),
                            ),

                          // 3. User GPS Position Marker
                          if (mapState.userLocation != null)
                            Marker(
                              point: mapState.userLocation!,
                              width: 36,
                              height: 36,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary.withOpacity(0.25),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 15,
                                    height: 15,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primary,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),

                  // Map Floating Controls
                  Positioned(
                    top: 14,
                    right: 14,
                    child: Column(
                      children: [
                        _MapActionButton(icon: Icons.add, tooltip: 'Zoom In', onTap: _zoomIn),
                        const SizedBox(height: 6),
                        _MapActionButton(icon: Icons.remove, tooltip: 'Zoom Out', onTap: _zoomOut),
                        const SizedBox(height: 6),
                        _MapActionButton(
                          icon: Icons.public,
                          tooltip: 'Fit Global World View',
                          onTap: _resetWorld,
                        ),
                        const SizedBox(height: 6),
                        _MapActionButton(
                          icon: Icons.filter_center_focus,
                          tooltip: 'Focus Tunisian SOC Region',
                          onTap: _focusTunisia,
                        ),
                        const SizedBox(height: 6),
                        _MapActionButton(
                          icon: mapState.isLocating ? Icons.hourglass_top : Icons.my_location,
                          tooltip: 'Locate My Position',
                          onTap: mapState.isLocating
                              ? () {}
                              : () async {
                                  await controller.locateUser();
                                  if (ref.read(threatMapProvider).locationError != null) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(ref.read(threatMapProvider).locationError!),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                },
                        ),
                      ],
                    ),
                  ),

                  // Bottom Legend & Active Counters Overlay
                  Positioned(
                    bottom: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withOpacity(0.92),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Wrap(
                        spacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF991B1B), shape: BoxShape.circle)),
                              const SizedBox(width: 4),
                              Text('Crit', style: mono(size: 10, weight: FontWeight.w700)),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle)),
                              const SizedBox(width: 4),
                              Text('High', style: mono(size: 10, weight: FontWeight.w700)),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFF97316), shape: BoxShape.circle)),
                              const SizedBox(width: 4),
                              Text('Med', style: mono(size: 10, weight: FontWeight.w700)),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFEAB308), shape: BoxShape.circle)),
                              const SizedBox(width: 4),
                              Text('Low', style: mono(size: 10, weight: FontWeight.w700)),
                            ],
                          ),
                          const VerticalDivider(width: 16),
                          Text(
                            '${visibleMarkers.length} origin IPs · ${mapState.totalGeolocatedAttacks} attacks',
                            style: mono(size: 11, weight: FontWeight.w700, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Selected Attack Threat Detail Card
          if (mapState.selectedThreatMarker != null) ...[
            _ThreatMarkerDetailCard(
              marker: mapState.selectedThreatMarker!,
              onClose: () => controller.selectThreatMarker(null),
              onInspectFlows: () {
                context.go('/threat-explorer');
              },
              onSmsAlert: () {
                final m = mapState.selectedThreatMarker!;
                final msg = 'SENTINEL INCIDENT ALERT\n'
                    'Origin IP: ${m.sourceIp} (${m.geoLocation.country ?? "Unknown"})\n'
                    'Classification: ${m.dominantCategory.label} (${m.highestSeverity.label})\n'
                    'Attack Vector: ${m.dominantAttackType} (${m.eventCount} events)\n'
                    'Targets: ${m.targetIps.join(", ")}\n'
                    'Action: Firewall egress drop recommended.';
                smsService.composeSms(body: msg);
              },
              onVoiceCall: () {
                voiceService.openDialer();
              },
            ),
            const SizedBox(height: 16),
          ],

          // Selected SOC Facility Detail Card
          if (mapState.selectedLocation != null) ...[
            _LocationDetailCard(
              location: mapState.selectedLocation!,
              onClose: () => controller.selectLocation(null),
              onCall: () async {
                final result = await voiceService.openNativeDialer(mapState.selectedLocation!.phone);
                if (context.mounted && result.message != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(result.message!), behavior: SnackBarBehavior.floating),
                  );
                }
              },
              onSms: () async {
                final msg = 'SENTINEL SOC Alert: Active incident reported at node ${mapState.selectedLocation!.name}. Immediate response requested.';
                final result = await smsService.dispatchSms(
                  recipient: mapState.selectedLocation!.phone,
                  body: msg,
                );
                if (context.mounted && result.feedbackMessage != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(result.feedbackMessage!), behavior: SnackBarBehavior.floating),
                  );
                }
              },
              onNavigate: () async {
                final ok = await controller.openNavigationHandoff(mapState.selectedLocation!);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open external navigation application.'), behavior: SnackBarBehavior.floating),
                  );
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab(
    BuildContext context,
    ThreatMapState mapState,
    ThreatMapController controller,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // KPI Metric Tiles
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _kpiBox('Geolocated Events', '${mapState.totalGeolocatedAttacks}', LucideIcons.globe, AppColors.info),
              _kpiBox('Malicious Public IPs', '${mapState.uniqueMaliciousSourceIps}', LucideIcons.shieldAlert, AppColors.danger),
              _kpiBox('Suspicious Public IPs', '${mapState.uniqueSuspiciousSourceIps}', LucideIcons.triangleAlert, const Color(0xFFF97316)),
              _kpiBox('Origin Countries', '${mapState.countryStats.length}', LucideIcons.mapPin, AppColors.cyan),
              _kpiBox('Internal Threats', '${mapState.internalPrivateThreatsCount}', LucideIcons.network, AppColors.purple),
            ],
          ),
          const SizedBox(height: 16),

          // Country-Level Threat Distribution Table
          SentinelCard(
            title: 'Country-Level Threat Origin Distribution',
            child: mapState.countryStats.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(child: Text('No geographical threat records collected yet.')),
                  )
                : ScrollTable(
                    numeric: const {2, 3, 4},
                    columns: const [
                      'Country Origin',
                      'Code',
                      'Total Attacks',
                      'Unique IPs',
                      'Critical Incidents',
                      'Dominant Attack Vector',
                    ],
                    rows: [
                      for (final c in mapState.countryStats)
                        [
                          Text(c.countryName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(c.countryCode, style: mono(size: 11.5, color: AppColors.cyan)),
                          Text('${c.totalAttacks}', style: mono(size: 12, weight: FontWeight.w700)),
                          Text('${c.uniqueSourceIps}', style: mono(size: 12)),
                          Text(
                            '${c.criticalAlerts} (${(c.criticalRatio * 100).toStringAsFixed(0)}%)',
                            style: mono(
                              size: 12,
                              weight: FontWeight.w700,
                              color: c.criticalAlerts > 0 ? AppColors.danger : AppColors.textSecondary,
                            ),
                          ),
                          StatusBadge(c.dominantAttackType, color: classColor(c.dominantAttackType)),
                        ],
                    ],
                  ),
          ),
          const SizedBox(height: 16),

          // Most Frequently Observed Source IP Addresses
          SentinelCard(
            title: 'Top Identified Threat Source IP Addresses',
            child: mapState.threatMarkers.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(child: Text('No public attacking IP addresses observed.')),
                  )
                : ScrollTable(
                    numeric: const {2, 7},
                    onTapRow: (idx) {
                      _focusThreatMarker(mapState.threatMarkers[idx]);
                      _tabController.animateTo(0);
                    },
                    columns: const [
                      'Source IP Address',
                      'Estimated Location',
                      'Events',
                      'Severity',
                      'Classification',
                      'Dominant Vector',
                      'First Seen',
                      'Avg Conf.',
                    ],
                    rows: [
                      for (final m in mapState.threatMarkers.take(25))
                        [
                          Text(m.sourceIp, style: mono(size: 12, weight: FontWeight.w700, color: AppColors.info)),
                          Text(
                            m.geoLocation.locationDescription,
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text('${m.eventCount}', style: mono(size: 12, weight: FontWeight.w700)),
                          StatusBadge(m.highestSeverity.label, color: m.color),
                          StatusBadge(m.dominantCategory.label, color: m.dominantCategory.color),
                          StatusBadge(m.dominantAttackType, color: classColor(m.dominantAttackType)),
                          Text(m.firstSeen.toIso8601String().substring(11, 19), style: mono(size: 11)),
                          Text('${(m.averageConfidence * 100).toStringAsFixed(0)}%', style: mono(size: 11.5)),
                        ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _kpiBox(String label, String value, IconData icon, Color color) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: mono(size: 10, color: AppColors.textSecondary)),
              Text(value, style: mono(size: 15, weight: FontWeight.w700, color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttackThreatMarkerWidget extends StatelessWidget {
  const _AttackThreatMarkerWidget({
    required this.marker,
    required this.isSelected,
  });

  final GeographicalThreatMarker marker;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final col = marker.color;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: isSelected ? 42 : 32,
          height: isSelected ? 42 : 32,
          decoration: BoxDecoration(
            color: col.withOpacity(0.9),
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? Colors.white : Colors.white.withOpacity(0.8),
              width: isSelected ? 3.0 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: col.withOpacity(isSelected ? 0.7 : 0.4),
                blurRadius: isSelected ? 10 : 5,
                spreadRadius: isSelected ? 3 : 1,
              ),
            ],
          ),
          child: Center(
            child: Icon(
              marker.dominantCategory == TrafficCategory.malicious
                  ? LucideIcons.flame
                  : LucideIcons.triangleAlert,
              size: isSelected ? 20 : 15,
              color: Colors.white,
            ),
          ),
        ),

        // Event Count Pill
        if (marker.eventCount > 1)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.85),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: col, width: 1.2),
              ),
              child: Text(
                '${marker.eventCount}',
                style: mono(size: 9, weight: FontWeight.w800, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}

class _SocMarkerWidget extends StatelessWidget {
  const _SocMarkerWidget({
    required this.location,
    required this.isSelected,
  });

  final SocLocation location;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: location.color,
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? Colors.white : Colors.white.withOpacity(0.85),
          width: isSelected ? 3.5 : 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: location.color.withOpacity(isSelected ? 0.6 : 0.35),
            blurRadius: isSelected ? 12 : 6,
            spreadRadius: isSelected ? 4 : 1,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          location.icon,
          size: isSelected ? 24 : 18,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _ThreatMarkerDetailCard extends StatelessWidget {
  const _ThreatMarkerDetailCard({
    required this.marker,
    required this.onClose,
    required this.onInspectFlows,
    required this.onSmsAlert,
    required this.onVoiceCall,
  });

  final GeographicalThreatMarker marker;
  final VoidCallback onClose;
  final VoidCallback onInspectFlows;
  final VoidCallback onSmsAlert;
  final VoidCallback onVoiceCall;

  @override
  Widget build(BuildContext context) {
    final geo = marker.geoLocation;

    return SentinelCard(
      title: 'Observed Threat Origin: ${marker.sourceIp}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusBadge(marker.highestSeverity.label, color: marker.color),
          const SizedBox(width: 6),
          StatusBadge(marker.dominantAttackType, color: classColor(marker.dominantAttackType)),
          const SizedBox(width: 8),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Close Inspector',
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Geolocation Details Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estimated Country: ${geo.country ?? "Unknown"} (${geo.countryCode ?? "XX"})',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 3),
                          Text('City / Region: ${geo.city ?? "N/A"}, ${geo.region ?? "N/A"}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(height: 3),
                          Text(
                            'Coordinates: ${geo.latitude?.toStringAsFixed(4)}, ${geo.longitude?.toStringAsFixed(4)}',
                            style: mono(size: 11, color: AppColors.cyan),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Associated Events: ${marker.eventCount}', style: mono(size: 12, weight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text('IP Scope: ${geo.ipType.label}', style: mono(size: 11, color: AppColors.textSecondary)),
                          const SizedBox(height: 3),
                          Text('ISP/ASN: ${geo.isp ?? geo.asn ?? "Commercial / Cloud"}',
                              overflow: TextOverflow.ellipsis,
                              style: mono(size: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16, color: AppColors.border),
                Row(
                  children: [
                    Expanded(child: _miniInfo('Protocols', marker.protocols.join(', '))),
                    Expanded(child: _miniInfo('Target Subnets', marker.targetIps.take(2).join(', '))),
                    Expanded(child: _miniInfo('Target Ports', marker.targetPorts.take(3).join(', '))),
                    Expanded(
                      child: _miniInfo(
                        'Time Range',
                        '${marker.firstSeen.toIso8601String().substring(11, 16)} - ${marker.lastSeen.toIso8601String().substring(11, 16)}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Technical Disclaimer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.info, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    geo.disclaimer,
                    style: mono(size: 10, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action Buttons
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onInspectFlows,
                icon: const Icon(LucideIcons.search, size: 15),
                label: const Text('Inspect in Threat Explorer'),
              ),
              OutlinedButton.icon(
                onPressed: onSmsAlert,
                icon: const Icon(LucideIcons.messageSquare, size: 15),
                label: const Text('Dispatch SMS Alert'),
              ),
              OutlinedButton.icon(
                onPressed: onVoiceCall,
                icon: const Icon(LucideIcons.phone, size: 15),
                label: const Text('Call SOC Desk'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: marker.sourceIp));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('IP address copied to clipboard')),
                  );
                },
                icon: const Icon(LucideIcons.copy, size: 15),
                label: const Text('Copy IP'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: mono(size: 10, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: mono(size: 11, weight: FontWeight.w600)),
      ],
    );
  }
}

class _MapActionButton extends StatelessWidget {
  const _MapActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface.withOpacity(0.94),
        borderRadius: BorderRadius.circular(8),
        elevation: 3,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _LocationDetailCard extends StatelessWidget {
  const _LocationDetailCard({
    required this.location,
    required this.onClose,
    required this.onCall,
    required this.onSms,
    required this.onNavigate,
  });

  final SocLocation location;
  final VoidCallback onClose;
  final VoidCallback onCall;
  final VoidCallback onSms;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    return SentinelCard(
      title: location.name,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusBadge(location.severity.toUpperCase(), color: location.color),
          const SizedBox(width: 8),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Close',
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(location.details, style: const TextStyle(fontSize: 13, height: 1.45)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('City: ${location.city}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('Subnet: ${location.ipRange}', style: mono(size: 11, color: AppColors.cyan)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Engineer: ${location.onCallEngineer}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('Phone: ${location.phone}', style: mono(size: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Servers: ${location.serverCount}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        'Active Incidents: ${location.activeIncidents}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: location.activeIncidents > 0 ? AppColors.danger : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onCall,
                icon: const Icon(Icons.phone_in_talk, size: 16),
                label: Text('Call (${location.phone})'),
              ),
              OutlinedButton.icon(
                onPressed: onSms,
                icon: const Icon(Icons.sms_outlined, size: 16),
                label: const Text('Send Native SMS'),
              ),
              OutlinedButton.icon(
                onPressed: onNavigate,
                icon: const Icon(Icons.directions_outlined, size: 16),
                label: const Text('Navigation (Handoff)'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

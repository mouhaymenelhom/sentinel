import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/network_flow.dart';

/// Categorization of IP addresses according to IANA specifications.
enum IpType {
  publicIpv4,
  publicIpv6,
  private,
  loopback,
  reserved,
  invalid;

  String get label {
    switch (this) {
      case IpType.publicIpv4:
        return 'Public IPv4';
      case IpType.publicIpv6:
        return 'Public IPv6';
      case IpType.private:
        return 'Private (RFC 1918)';
      case IpType.loopback:
        return 'Loopback (Localhost)';
      case IpType.reserved:
        return 'Reserved / Non-Routable';
      case IpType.invalid:
        return 'Malformed Address';
    }
  }

  bool get isGeolocatable =>
      this == IpType.publicIpv4 || this == IpType.publicIpv6;
}

/// Estimated geographic resolution for a network IP address.
class GeoLocationRecord {
  const GeoLocationRecord({
    required this.ip,
    required this.ipType,
    required this.isResolved,
    this.country,
    this.countryCode,
    this.city,
    this.region,
    this.latitude,
    this.longitude,
    this.asn,
    this.isp,
    this.disclaimer =
        'Estimated network routing origin — Not confirmed physical attacker location (may reflect VPN/Proxy/Cloud exit node)',
  });

  final String ip;
  final IpType ipType;
  final bool isResolved;
  final String? country;
  final String? countryCode;
  final String? city;
  final String? region;
  final double? latitude;
  final double? longitude;
  final String? asn;
  final String? isp;
  final String disclaimer;

  bool get hasCoordinates => latitude != null && longitude != null;
  LatLng? get coordinates =>
      hasCoordinates ? LatLng(latitude!, longitude!) : null;

  String get locationDescription {
    if (!isResolved || !hasCoordinates) {
      return ipType == IpType.private
          ? 'Internal Private Network (${ipType.label})'
          : 'Unresolved Origin (${ipType.label})';
    }
    final parts = <String>[];
    if (city != null && city!.isNotEmpty) parts.add(city!);
    if (region != null && region!.isNotEmpty && region != city) parts.add(region!);
    if (country != null && country!.isNotEmpty) parts.add(country!);
    return parts.join(', ');
  }

  static const unresolvable = GeoLocationRecord(
    ip: '0.0.0.0',
    ipType: IpType.reserved,
    isResolved: false,
  );
}

/// An aggregated threat marker representing one or more security events
/// originating from a specific source IP or geographical cluster.
class GeographicalThreatMarker {
  const GeographicalThreatMarker({
    required this.sourceIp,
    required this.geoLocation,
    required this.eventCount,
    required this.highestSeverity,
    required this.dominantCategory,
    required this.dominantAttackType,
    required this.firstSeen,
    required this.lastSeen,
    required this.associatedFlowIds,
    required this.protocols,
    required this.targetIps,
    required this.targetPorts,
    required this.detectionMethods,
    required this.averageConfidence,
  });

  final String sourceIp;
  final GeoLocationRecord geoLocation;
  final int eventCount;
  final ThreatSeverity highestSeverity;
  final TrafficCategory dominantCategory;
  final String dominantAttackType;
  final DateTime firstSeen;
  final DateTime lastSeen;
  final List<String> associatedFlowIds;
  final Set<String> protocols;
  final Set<String> targetIps;
  final Set<int> targetPorts;
  final Set<String> detectionMethods;
  final double averageConfidence;

  LatLng get coordinates => geoLocation.coordinates ?? const LatLng(0, 0);

  Color get color {
    switch (highestSeverity) {
      case ThreatSeverity.critical:
        return const Color(0xFF991B1B); // Dark Red
      case ThreatSeverity.high:
        return const Color(0xFFEF4444); // Red
      case ThreatSeverity.medium:
        return const Color(0xFFF97316); // Orange
      case ThreatSeverity.low:
        return const Color(0xFFEAB308); // Yellow
      case ThreatSeverity.informational:
      default:
        return AppColors.info; // Neutral Cyan/Blue
    }
  }
}

/// Aggregated threat statistics per country for intelligence dashboards.
class CountryThreatStat {
  const CountryThreatStat({
    required this.countryName,
    required this.countryCode,
    required this.totalAttacks,
    required this.uniqueSourceIps,
    required this.criticalAlerts,
    required this.dominantAttackType,
    required this.latitude,
    required this.longitude,
  });

  final String countryName;
  final String countryCode;
  final int totalAttacks;
  final int uniqueSourceIps;
  final int criticalAlerts;
  final String dominantAttackType;
  final double latitude;
  final double longitude;

  double get criticalRatio =>
      totalAttacks > 0 ? criticalAlerts / totalAttacks : 0.0;
}

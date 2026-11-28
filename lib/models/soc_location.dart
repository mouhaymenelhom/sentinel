import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:sentinel/core/theme/app_colors.dart';

/// A monitored Security Operations Center, Data Center, or Network Gateway.
class SocLocation {
  const SocLocation({
    required this.id,
    required this.name,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.severity,
    required this.serverCount,
    required this.activeIncidents,
    required this.onCallEngineer,
    required this.phone,
    required this.ipRange,
    required this.details,
  });

  final String id;
  final String name;
  final String city;
  final double latitude;
  final double longitude;
  final String severity; // 'Critical', 'Warning', 'Normal'
  final int serverCount;
  final int activeIncidents;
  final String onCallEngineer;
  final String phone;
  final String ipRange;
  final String details;

  LatLng get coordinates => LatLng(latitude, longitude);

  Color get color {
    switch (severity.toLowerCase()) {
      case 'critical':
        return AppColors.danger;
      case 'warning':
        return AppColors.warning;
      case 'normal':
      default:
        return AppColors.success;
    }
  }

  IconData get icon {
    switch (severity.toLowerCase()) {
      case 'critical':
        return Icons.crisis_alert;
      case 'warning':
        return Icons.warning_amber_rounded;
      case 'normal':
      default:
        return Icons.shield_outlined;
    }
  }
}

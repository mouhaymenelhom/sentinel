import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sentinel/controllers/threat_map_controller.dart';
import 'package:sentinel/controllers/traffic_monitoring_controller.dart';
import 'package:sentinel/models/geo_threat.dart';
import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/services/ip_validator_service.dart';
import 'package:sentinel/services/local_geoip_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IpValidatorService Scope Classification', () {
    const validator = IpValidatorService();

    test('Identifies Public IPv4 addresses as geolocatable', () {
      expect(validator.classifyIp('185.220.101.5'), IpType.publicIpv4);
      expect(validator.classifyIp('140.82.112.4'), IpType.publicIpv4);
      expect(validator.classifyIp('196.203.42.1'), IpType.publicIpv4);
      expect(validator.classifyIp('8.8.8.8'), IpType.publicIpv4);
      expect(validator.isGeolocatable('185.220.101.5'), isTrue);
    });

    test('Identifies Public IPv6 addresses as geolocatable', () {
      expect(validator.classifyIp('2001:4860:4860::8888'), IpType.publicIpv6);
      expect(validator.classifyIp('2600:1400:1::1'), IpType.publicIpv6);
      expect(validator.isGeolocatable('2001:4860:4860::8888'), isTrue);
    });

    test('Strictly rejects Private RFC 1918 addresses from geolocation', () {
      expect(validator.classifyIp('10.0.0.1'), IpType.private);
      expect(validator.classifyIp('10.24.8.19'), IpType.private);
      expect(validator.classifyIp('172.16.5.2'), IpType.private);
      expect(validator.classifyIp('172.31.255.254'), IpType.private);
      expect(validator.classifyIp('192.168.1.1'), IpType.private);
      expect(validator.classifyIp('192.168.10.25'), IpType.private);
      expect(validator.isGeolocatable('192.168.1.1'), isFalse);
      expect(validator.isGeolocatable('10.0.0.1'), isFalse);
    });

    test('Strictly rejects Loopback addresses', () {
      expect(validator.classifyIp('127.0.0.1'), IpType.loopback);
      expect(validator.classifyIp('127.255.255.255'), IpType.loopback);
      expect(validator.classifyIp('::1'), IpType.loopback);
      expect(validator.isGeolocatable('127.0.0.1'), isFalse);
      expect(validator.isGeolocatable('::1'), isFalse);
    });

    test('Strictly rejects Reserved, Multicast, and Non-routable addresses', () {
      expect(validator.classifyIp('0.0.0.0'), IpType.reserved);
      expect(validator.classifyIp('169.254.1.1'), IpType.reserved); // Link-local
      expect(validator.classifyIp('100.64.0.1'), IpType.reserved); // CGNAT
      expect(validator.classifyIp('224.0.0.1'), IpType.reserved); // Multicast
      expect(validator.classifyIp('240.0.0.1'), IpType.reserved); // Future use
      expect(validator.classifyIp('255.255.255.255'), IpType.reserved); // Broadcast
      expect(validator.classifyIp('fe80::1'), IpType.reserved); // IPv6 Link-Local
      expect(validator.classifyIp('ff02::1'), IpType.reserved); // IPv6 Multicast
      expect(validator.isGeolocatable('224.0.0.1'), isFalse);
    });

    test('Rejects malformed and invalid addresses', () {
      expect(validator.classifyIp('999.999.999.999'), IpType.invalid);
      expect(validator.classifyIp('192.168.1'), IpType.invalid);
      expect(validator.classifyIp('not-an-ip'), IpType.invalid);
      expect(validator.classifyIp(''), IpType.invalid);
      expect(validator.isGeolocatable(''), isFalse);
    });
  });

  group('LocalGeoIpService Offline Resolution & Caching', () {
    final geoService = LocalGeoIpService();

    setUp(() {
      geoService.clearCache();
    });

    test('Resolves known public IPv4 addresses with coordinates and metadata', () {
      final recordDe = geoService.resolve('185.220.101.5');
      expect(recordDe.isResolved, isTrue);
      expect(recordDe.country, 'Germany');
      expect(recordDe.countryCode, 'DE');
      expect(recordDe.city, 'Frankfurt');
      expect(recordDe.hasCoordinates, isTrue);
      expect(recordDe.latitude, closeTo(50.11, 0.5));
      expect(recordDe.longitude, closeTo(8.68, 0.5));
      expect(recordDe.disclaimer, contains('Estimated network routing origin'));

      final recordUs = geoService.resolve('140.82.112.4');
      expect(recordUs.isResolved, isTrue);
      expect(recordUs.country, 'United States');
      expect(recordUs.countryCode, 'US');

      final recordTn = geoService.resolve('196.203.50.84');
      expect(recordTn.isResolved, isTrue);
      expect(recordTn.country, 'Tunisia');
      expect(recordTn.countryCode, 'TN');
    });

    test('Resolves public IPv6 addresses', () {
      final recordV6 = geoService.resolve('2001:4860:4860::8888');
      expect(recordV6.isResolved, isTrue);
      expect(recordV6.ipType, IpType.publicIpv6);
      expect(recordV6.country, 'United States');
      expect(recordV6.hasCoordinates, isTrue);
    });

    test('Never fabricates coordinates for private or reserved IPs', () {
      final recordPrivate = geoService.resolve('10.24.8.19');
      expect(recordPrivate.isResolved, isFalse);
      expect(recordPrivate.hasCoordinates, isFalse);
      expect(recordPrivate.latitude, isNull);
      expect(recordPrivate.longitude, isNull);
      expect(recordPrivate.ipType, IpType.private);

      final recordLoopback = geoService.resolve('127.0.0.1');
      expect(recordLoopback.isResolved, isFalse);
      expect(recordLoopback.hasCoordinates, isFalse);
    });

    test('In-memory cache accelerates repeated lookups', () {
      expect(geoService.cacheSize, 0);

      // First lookup
      final rec1 = geoService.resolve('185.220.101.5');
      expect(geoService.cacheSize, 1);

      // Second lookup should return cached instance
      final rec2 = geoService.resolve('185.220.101.5');
      expect(geoService.cacheSize, 1);
      expect(identical(rec1, rec2), isTrue);
    });
  });

  group('Geographical Threat Map Integration & Controller', () {
    test('ThreatMapController extracts and aggregates markers from traffic flows', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(threatMapProvider);

      // Verify that markers exist and represent geolocated threats
      expect(state.threatMarkers, isNotEmpty);
      expect(state.countryStats, isNotEmpty);

      // Verify that markers only contain valid coordinates
      for (final marker in state.threatMarkers) {
        expect(marker.geoLocation.hasCoordinates, isTrue);
        expect(marker.eventCount, greaterThanOrEqualTo(1));
        expect(marker.sourceIp, isNotEmpty);
        expect(marker.highestSeverity, isNotNull);
      }
    });

    test('Country-level statistics aggregate total attacks and unique IPs correctly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(threatMapProvider);
      final stats = state.countryStats;

      expect(stats, isNotEmpty);
      for (final c in stats) {
        expect(c.countryName, isNotEmpty);
        expect(c.countryCode, isNotEmpty);
        expect(c.totalAttacks, greaterThanOrEqualTo(c.uniqueSourceIps));
        expect(c.criticalAlerts, greaterThanOrEqualTo(0));
      }

      // Total attacks in stats matches total geolocated attacks
      final totalStatAttacks = stats.fold<int>(0, (s, c) => s + c.totalAttacks);
      expect(totalStatAttacks, state.totalGeolocatedAttacks);
    });

    test('Filters correctly limit visible threat markers', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(threatMapProvider.notifier);

      // Test Severity Filter
      notifier.setSeverityFilter('Critical');
      final criticalMarkers = container.read(threatMapProvider).visibleThreatMarkers;
      expect(criticalMarkers.every((m) => m.highestSeverity == ThreatSeverity.critical), isTrue);

      // Test Layer Switcher
      notifier.setActiveLayer('SOC');
      expect(container.read(threatMapProvider).visibleThreatMarkers, isEmpty);
      expect(container.read(threatMapProvider).visibleLocations, isNotEmpty);

      notifier.setActiveLayer('Attacks');
      expect(container.read(threatMapProvider).visibleLocations, isEmpty);
      expect(container.read(threatMapProvider).visibleThreatMarkers, isNotEmpty);
    });
  });
}

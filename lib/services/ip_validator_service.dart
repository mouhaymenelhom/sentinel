import 'package:sentinel/models/geo_threat.dart';

/// Service responsible for validating IP addresses and classifying them into
/// Public, Private (RFC 1918), Loopback, Reserved, and Non-routable scopes.
class IpValidatorService {
  const IpValidatorService();

  static const instance = IpValidatorService();

  /// Determines the [IpType] scope of the given [rawIp].
  IpType classifyIp(String rawIp) {
    final ip = rawIp.trim();
    if (ip.isEmpty) return IpType.invalid;

    // Check for IPv4
    if (_isIpv4(ip)) {
      return _classifyIpv4(ip);
    }

    // Check for IPv6
    if (_isIpv6(ip)) {
      return _classifyIpv6(ip);
    }

    return IpType.invalid;
  }

  /// Whether the IP is a routable public address that can be geolocated.
  /// (Strictly excludes private, loopback, and reserved addresses).
  bool isGeolocatable(String ip) {
    final type = classifyIp(ip);
    return type.isGeolocatable;
  }

  bool _isIpv4(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null || n < 0 || n > 255) return false;
      if (p.length > 1 && p.startsWith('0')) return false; // leading zero rejection
    }
    return true;
  }

  IpType _classifyIpv4(String ip) {
    final parts = ip.split('.').map(int.parse).toList();
    final a = parts[0];
    final b = parts[1];

    // Loopback (127.0.0.0/8)
    if (a == 127) {
      return IpType.loopback;
    }

    // Private IPv4 (RFC 1918)
    // 10.0.0.0/8
    if (a == 10) {
      return IpType.private;
    }
    // 172.16.0.0/12 (172.16.0.0 - 172.31.255.255)
    if (a == 172 && b >= 16 && b <= 31) {
      return IpType.private;
    }
    // 192.168.0.0/16
    if (a == 192 && b == 168) {
      return IpType.private;
    }

    // Reserved & Non-routable IPv4:
    // 0.0.0.0/8 ("This" network)
    if (a == 0) {
      return IpType.reserved;
    }
    // 100.64.0.0/10 (Carrier-Grade NAT: 100.64.0.0 - 100.127.255.255)
    if (a == 100 && b >= 64 && b <= 127) {
      return IpType.reserved;
    }
    // 169.254.0.0/16 (Link-Local)
    if (a == 169 && b == 254) {
      return IpType.reserved;
    }
    // 192.0.0.0/24 (IETF Protocol Assignments)
    // 192.0.2.0/24 (TEST-NET-1)
    if (a == 192 && b == 0) {
      return IpType.reserved;
    }
    // 198.18.0.0/15 (Benchmarking: 198.18.0.0 - 198.19.255.255)
    if (a == 198 && (b == 18 || b == 19)) {
      return IpType.reserved;
    }
    // 198.51.100.0/24 (TEST-NET-2)
    if (a == 198 && b == 51 && parts[2] == 100) {
      return IpType.reserved;
    }
    // 203.0.113.0/24 (TEST-NET-3)
    if (a == 203 && b == 0 && parts[2] == 113) {
      return IpType.reserved;
    }
    // 224.0.0.0/4 (Multicast: 224.0.0.0 - 239.255.255.255)
    if (a >= 224 && a <= 239) {
      return IpType.reserved;
    }
    // 240.0.0.0/4 (Reserved / Future use: 240.0.0.0 - 255.255.255.255)
    if (a >= 240) {
      return IpType.reserved;
    }

    return IpType.publicIpv4;
  }

  bool _isIpv6(String ip) {
    if (!ip.contains(':')) return false;
    final parts = ip.split('::');
    if (parts.length > 2) return false; // At most one '::'

    final pieces = <String>[];
    if (parts.length == 1) {
      pieces.addAll(ip.split(':'));
      if (pieces.length != 8) return false;
    } else {
      final left = parts[0].isEmpty ? <String>[] : parts[0].split(':');
      final right = parts[1].isEmpty ? <String>[] : parts[1].split(':');
      if (left.length + right.length >= 8) return false;
      pieces.addAll(left);
      pieces.addAll(right);
    }

    for (final p in pieces) {
      if (p.isEmpty || p.length > 4) return false;
      if (int.tryParse(p, radix: 16) == null) return false;
    }
    return true;
  }

  IpType _classifyIpv6(String ip) {
    final lower = ip.toLowerCase();

    // Loopback (::1)
    if (lower == '::1' || lower == '0:0:0:0:0:0:0:1') {
      return IpType.loopback;
    }
    // Unspecified (::)
    if (lower == '::' || lower == '0:0:0:0:0:0:0:0') {
      return IpType.reserved;
    }

    // Unique Local Addresses (fc00::/7 -> fc.. or fd..)
    if (lower.startsWith('fc') || lower.startsWith('fd')) {
      return IpType.private;
    }

    // Link-Local (fe80::/10 -> fe8, fe9, fea, feb)
    if (lower.startsWith('fe8') ||
        lower.startsWith('fe9') ||
        lower.startsWith('fea') ||
        lower.startsWith('feb')) {
      return IpType.reserved;
    }

    // Multicast (ff00::/8)
    if (lower.startsWith('ff')) {
      return IpType.reserved;
    }

    return IpType.publicIpv6;
  }
}

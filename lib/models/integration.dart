import 'package:flutter/widgets.dart';

/// An external service SENTINEL can connect to (simulated).
class Integration {
  const Integration({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    this.connected = false,
    this.showsApiUrl = false,
  });
  final String id, name, description;
  final IconData icon;
  final Color color;
  final bool connected;

  /// The FastAPI backend card also shows the configured base URL.
  final bool showsApiUrl;

  Integration copyWith({bool? connected}) => Integration(
        id: id,
        name: name,
        description: description,
        icon: icon,
        color: color,
        connected: connected ?? this.connected,
        showsApiUrl: showsApiUrl,
      );
}

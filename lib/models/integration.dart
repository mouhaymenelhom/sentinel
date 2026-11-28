import 'package:flutter/widgets.dart';

/// An external service or internal subsystem SENTINEL connects to.
class Integration {
  const Integration({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    this.connected = false,
  });
  final String id, name, description;
  final IconData icon;
  final Color color;
  final bool connected;

  Integration copyWith({bool? connected}) => Integration(
        id: id,
        name: name,
        description: description,
        icon: icon,
        color: color,
        connected: connected ?? this.connected,
      );
}

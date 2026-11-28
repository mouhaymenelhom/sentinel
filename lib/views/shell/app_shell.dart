import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/session_controller.dart';
import 'package:sentinel/core/constants/breakpoints.dart';
import 'package:sentinel/core/constants/nav_items.dart';
import 'package:sentinel/views/shell/sidebar.dart';
import 'package:sentinel/views/shell/top_bar.dart';
import 'package:sentinel/views/shell/unauthorized_view.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(roleProvider);
    final desktop = Breakpoints.isDesktop(context);
    final item = navItemForLocation(location);
    final allowed = ref.watch(canAccessProvider(location));

    final content = SafeArea(
      bottom: false,
      child: Column(
        children: [
          Builder(
            builder: (ctx) => TopBar(
              title: item?.label ?? 'SENTINEL',
              onMenu: desktop ? null : () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, if (current != null) current],
              ),
              child: KeyedSubtree(
                key: ValueKey('$location-$role'),
                child: allowed ? child : UnauthorizedView(role: role),
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      drawer: desktop
          ? null
          : Builder(
              builder: (ctx) => Drawer(
                width: 280,
                child: Sidebar(
                  width: null,
                  location: location,
                  onNavigate: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
      body: Row(
        children: [
          if (desktop) Sidebar(location: location),
          Expanded(child: content),
        ],
      ),
    );
  }
}

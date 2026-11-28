import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/user_role.dart';

const _all = {UserRole.admin, UserRole.analyst, UserRole.viewer};
const _staff = {UserRole.admin, UserRole.analyst};
const _adminOnly = {UserRole.admin};

class NavItem {
  const NavItem(this.label, this.path, this.icon, this.roles,
      {this.badge, this.badgeColor});
  final String label;
  final String path;
  final IconData icon;
  final Set<UserRole> roles;
  final String? badge;
  final Color? badgeColor;
}

class NavSection {
  const NavSection(this.title, this.items);
  final String title;
  final List<NavItem> items;
}

const navSections = <NavSection>[
  NavSection('OVERVIEW', [
    NavItem('Dashboard', '/dashboard', LucideIcons.layoutDashboard, _all,
        badge: 'LIVE', badgeColor: AppColors.primary),
  ]),
  NavSection('SECURITY', [
    NavItem('Network Analysis', '/network-analysis', LucideIcons.activity, _staff),
    NavItem('Threat Explorer', '/threat-explorer', LucideIcons.search, _all,
        badge: '#124', badgeColor: AppColors.danger),
    NavItem('Threat Map', '/map', LucideIcons.mapPin, _all,
        badge: 'SOC', badgeColor: AppColors.cyan),
    NavItem('Analysis History', '/history', LucideIcons.history, _all),
    NavItem('Model Performance', '/model-performance', LucideIcons.chartColumn, _staff),
  ]),
  NavSection('COMMUNICATIONS CENTER', [
    NavItem('Communications Center', '/communications', LucideIcons.radio, _staff),
    NavItem('SMS Notifications', '/sms', LucideIcons.messageSquare, _staff),
    NavItem('Voice & Calls', '/voice', LucideIcons.phone, _staff),
  ]),
  NavSection('ADMINISTRATION', [
    NavItem('Identity & Access', '/iam', LucideIcons.shieldCheck, _adminOnly),
    NavItem('User Management', '/users', LucideIcons.users, _adminOnly),
    NavItem('Integrations', '/integrations', LucideIcons.plug, _adminOnly),
    NavItem('Settings', '/settings', LucideIcons.settings, _all),
  ]),
];

NavItem? navItemForLocation(String location) {
  for (final s in navSections) {
    for (final i in s.items) {
      if (location.startsWith(i.path)) return i;
    }
  }
  return null;
}

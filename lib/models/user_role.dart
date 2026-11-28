import 'package:flutter/material.dart';

import 'package:sentinel/core/theme/app_colors.dart';

enum UserRole {
  admin('Admin', AppColors.danger),
  analyst('Analyst', AppColors.primary),
  viewer('Viewer', AppColors.success);

  const UserRole(this.label, this.color);
  final String label;
  final Color color;
}

class MockUser {
  const MockUser(this.name, this.email, this.role);
  final String name;
  final String email;
  final UserRole role;

  String get initials =>
      name.split(' ').map((p) => p[0]).take(2).join().toUpperCase();
}

const mockUsers = {
  UserRole.admin: MockUser('Alex Chen', 'alex.chen@sentinel.io', UserRole.admin),
  UserRole.analyst:
      MockUser('Sarah Johnson', 'sarah.j@sentinel.io', UserRole.analyst),
  UserRole.viewer: MockUser('Mike Torres', 'mike.t@sentinel.io', UserRole.viewer),
};

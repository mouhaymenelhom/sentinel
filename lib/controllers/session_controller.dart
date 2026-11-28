import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/core/constants/nav_items.dart';
import 'package:sentinel/models/session_state.dart';
import 'package:sentinel/models/user_role.dart';

/// Who is "signed in" and which environment is selected.
/// Visual role simulation only - NOT security enforcement.
class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionState();

  void setRole(UserRole role) => state = state.copyWith(role: role);
  void setEnvironment(String env) => state = state.copyWith(environment: env);
}

final sessionProvider =
    NotifierProvider<SessionController, SessionState>(SessionController.new);

// Read-only slices of the session so views rebuild only on what they use.
final roleProvider =
    Provider<UserRole>((ref) => ref.watch(sessionProvider.select((s) => s.role)));

final envProvider = Provider<String>(
    (ref) => ref.watch(sessionProvider.select((s) => s.environment)));

final currentUserProvider =
    Provider<MockUser>((ref) => mockUsers[ref.watch(roleProvider)]!);

/// Whether the simulated role may open the page at [location].
final canAccessProvider = Provider.family<bool, String>((ref, location) {
  final item = navItemForLocation(location);
  return item == null || item.roles.contains(ref.watch(roleProvider));
});

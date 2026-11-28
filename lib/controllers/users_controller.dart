import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/models/managed_user.dart';
import 'package:sentinel/models/user_role.dart';

/// State + actions of the User Management screen (sample data in memory).
/// Auto-disposed: changes are page-scoped and not persisted.
class UsersController extends AutoDisposeNotifier<UsersState> {
  int _nextId = 5;

  @override
  UsersState build() => const UsersState(users: [
        ManagedUser(id: 1, name: 'Alex Chen', email: 'alex.chen@sentinel.io', role: UserRole.admin),
        ManagedUser(id: 2, name: 'Sarah Johnson', email: 'sarah.j@sentinel.io', role: UserRole.analyst),
        ManagedUser(id: 3, name: 'Mike Torres', email: 'mike.t@sentinel.io', role: UserRole.viewer),
        ManagedUser(id: 4, name: 'Lina Ben Salah', email: 'lina.bs@sentinel.io', role: UserRole.analyst, active: false),
      ]);

  void setQuery(String q) => state = state.copyWith(query: q);

  /// Returns false (and changes nothing) when the name is blank or the
  /// email has no '@'.
  bool add(String name, String email, UserRole role) {
    final n = name.trim(), e = email.trim();
    if (n.isEmpty || !e.contains('@')) return false;
    state = state.copyWith(users: [
      ...state.users,
      ManagedUser(id: _nextId++, name: n, email: e, role: role),
    ]);
    return true;
  }

  void setRole(int id, UserRole role) => _update(id, (u) => u.copyWith(role: role));
  void setActive(int id, bool active) => _update(id, (u) => u.copyWith(active: active));

  void remove(int id) => state =
      state.copyWith(users: state.users.where((u) => u.id != id).toList());

  void _update(int id, ManagedUser Function(ManagedUser) f) => state = state.copyWith(
      users: [for (final u in state.users) u.id == id ? f(u) : u]);
}

final usersProvider = NotifierProvider.autoDispose<UsersController, UsersState>(
    UsersController.new);

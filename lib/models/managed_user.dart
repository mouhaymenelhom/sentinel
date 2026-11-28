import 'package:sentinel/models/user_role.dart';

/// An account listed on the User Management screen.
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.active = true,
  });
  final int id;
  final String name, email;
  final UserRole role;
  final bool active;

  ManagedUser copyWith({UserRole? role, bool? active}) => ManagedUser(
        id: id,
        name: name,
        email: email,
        role: role ?? this.role,
        active: active ?? this.active,
      );

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        name.toLowerCase().contains(q) ||
        email.toLowerCase().contains(q);
  }
}

/// Users list plus the search box on the User Management screen.
class UsersState {
  const UsersState({required this.users, this.query = ''});
  final List<ManagedUser> users;
  final String query;

  List<ManagedUser> get visible => users.where((u) => u.matches(query)).toList();

  UsersState copyWith({List<ManagedUser>? users, String? query}) =>
      UsersState(users: users ?? this.users, query: query ?? this.query);
}

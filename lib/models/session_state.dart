import 'package:sentinel/models/user_role.dart';

/// Environments offered by the top-bar selector (mock).
const environments = [
  'PROD-GLOBAL-CORE',
  'PROD-EU-WEST',
  'STAGING',
  'DR-SITE',
];

/// Who is "signed in" and which environment is selected.
/// Visual role simulation only - NOT security enforcement.
class SessionState {
  const SessionState({
    this.role = UserRole.admin,
    this.environment = 'PROD-GLOBAL-CORE',
  });
  final UserRole role;
  final String environment;

  MockUser get user => mockUsers[role]!;

  SessionState copyWith({UserRole? role, String? environment}) => SessionState(
        role: role ?? this.role,
        environment: environment ?? this.environment,
      );
}

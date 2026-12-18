enum UserRole {
  administrator('administrator'),
  receptionist('receptionist'),
  server('server'),
  housekeeper('housekeeper');

  const UserRole(this.code);

  final String code;

  static UserRole fromCode(String code) => UserRole.values.firstWhere(
        (role) => role.code == code,
        orElse: () => UserRole.receptionist,
      );
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.permissions,
    required this.mustChangePassword,
  });

  final int id;
  final String username;
  final String displayName;
  final UserRole role;
  final Set<String> permissions;
  final bool mustChangePassword;

  bool can(String permission) =>
      permissions.contains('*') || permissions.contains(permission);

  AuthUser copyWith({bool? mustChangePassword}) => AuthUser(
        id: id,
        username: username,
        displayName: displayName,
        role: role,
        permissions: permissions,
        mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      );
}

class LoginResult {
  const LoginResult.success(this.user)
      : errorMessage = null,
        isLocked = false;
  const LoginResult.failure(this.errorMessage, {this.isLocked = false})
      : user = null;

  final AuthUser? user;
  final String? errorMessage;
  final bool isLocked;
}

abstract interface class AuthRepository {
  Future<bool> hasUsers();
  Future<void> createFirstAdmin(
      {required String username,
      required String displayName,
      required String passwordHash});
  Future<StoredAuthUser?> findUser(String username);
  Future<void> recordFailedLogin(int userId,
      {required int failedCount, required DateTime? lockedUntil});
  Future<void> recordSuccessfulLogin(int userId);
  Future<void> changePassword(int userId, String passwordHash);
}

class StoredAuthUser {
  const StoredAuthUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.passwordHash,
    required this.role,
    required this.permissions,
    required this.mustChangePassword,
    required this.failedLoginCount,
    required this.lockedUntil,
  });

  final int id;
  final String username;
  final String displayName;
  final String passwordHash;
  final UserRole role;
  final Set<String> permissions;
  final bool mustChangePassword;
  final int failedLoginCount;
  final DateTime? lockedUntil;
}

abstract interface class AuditRepository {
  Future<void> record(
      {required int? userId,
      required String action,
      required String entityType,
      int? entityId});
}

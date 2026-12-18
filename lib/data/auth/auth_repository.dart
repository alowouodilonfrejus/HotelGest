import 'dart:convert';

import 'package:drift/drift.dart';

import '../../logic/auth/auth_models.dart';
import '../database/app_database.dart';
import '../demo/demo_data_seeder.dart';

class DriftAuthRepository implements AuthRepository {
  DriftAuthRepository(this._database);

  final AppDatabase _database;

  @override
  Future<bool> hasUsers() async {
    final users = await (_database.select(_database.users)
          ..where((user) => user.isDeleted.equals(false)))
        .get();
    return users.isNotEmpty;
  }

  @override
  Future<void> createFirstAdmin(
      {required String username,
      required String displayName,
      required String passwordHash}) async {
    await _database.transaction(() async {
      if (await hasUsers()) return;
      final roleId = await _database.into(_database.roles).insert(
            RolesCompanion.insert(
              name: UserRole.administrator.code,
              permissionsJson: jsonEncode(['*']),
            ),
          );
      await _database.into(_database.users).insert(
            UsersCompanion.insert(
              username: username,
              displayName: displayName,
              passwordHash: passwordHash,
              roleId: roleId,
            ),
          );
    });
    await DemoDataSeeder(_database).seed(temporaryPasswordHash: passwordHash);
  }

  @override
  Future<StoredAuthUser?> findUser(String username) async {
    final query = _database.select(_database.users).join([
      innerJoin(_database.roles,
          _database.roles.id.equalsExp(_database.users.roleId)),
    ])
      ..where(_database.users.username.equals(username))
      ..where(_database.users.isDeleted.equals(false));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    final user = row.readTable(_database.users);
    final role = row.readTable(_database.roles);
    final permissions = (jsonDecode(role.permissionsJson) as List<dynamic>)
        .cast<String>()
        .toSet();
    return StoredAuthUser(
      id: user.id,
      username: user.username,
      displayName: user.displayName,
      passwordHash: user.passwordHash,
      role: UserRole.fromCode(role.name),
      permissions: permissions,
      mustChangePassword: user.mustChangePassword,
      failedLoginCount: user.failedLoginCount,
      lockedUntil: user.lockedUntil,
    );
  }

  @override
  Future<void> recordFailedLogin(int userId,
      {required int failedCount, required DateTime? lockedUntil}) async {
    await (_database.update(_database.users)
          ..where((user) => user.id.equals(userId)))
        .write(
      UsersCompanion(
        failedLoginCount: Value(failedCount),
        lockedUntil: Value(lockedUntil),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> recordSuccessfulLogin(int userId) async {
    await (_database.update(_database.users)
          ..where((user) => user.id.equals(userId)))
        .write(
      UsersCompanion(
        failedLoginCount: const Value(0),
        lockedUntil: const Value(null),
        lastLoginAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> changePassword(int userId, String passwordHash) async {
    await (_database.update(_database.users)
          ..where((user) => user.id.equals(userId)))
        .write(
      UsersCompanion(
        passwordHash: Value(passwordHash),
        mustChangePassword: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}

class DriftAuditRepository implements AuditRepository {
  DriftAuditRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> record(
      {required int? userId,
      required String action,
      required String entityType,
      int? entityId}) {
    return _database.into(_database.auditLog).insert(
          AuditLogCompanion.insert(
            userId: Value(userId),
            action: action,
            entityType: entityType,
            entityId: Value(entityId),
          ),
        );
  }
}

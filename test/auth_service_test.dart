import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/core/errors/app_exception.dart';
import 'package:hotelgest/logic/auth/auth_models.dart';
import 'package:hotelgest/logic/auth/auth_service.dart';
import 'package:hotelgest/logic/auth/authorization_service.dart';
import 'package:hotelgest/logic/auth/session_timeout.dart';

void main() {
  test('phase 2 creates a bcrypt-protected administrator account', () async {
    final repository = _FakeAuthRepository();
    final audit = _FakeAuditRepository();
    final service = AuthService(repository: repository, auditRepository: audit);

    await service.createFirstAdmin(password: 'HotelGest1');

    expect(repository.user!.passwordHash, isNot('HotelGest1'));
    expect(await service.isFirstLaunch(), isFalse);
    expect(audit.actions, contains('first_admin_created'));
  });

  test('RG14 rejects an operation when the role lacks the permission', () {
    const user = AuthUser(
      id: 2,
      username: 'serveur',
      displayName: 'Serveur',
      role: UserRole.server,
      permissions: {'consumptions.write'},
      mustChangePassword: false,
    );

    expect(
      () => const AuthorizationService().ensureCan(user, 'invoices.close'),
      throwsA(isA<AppException>()),
    );
  });

  test('locks an account after five invalid passwords', () async {
    final repository = _FakeAuthRepository();
    final service = AuthService(
        repository: repository, auditRepository: _FakeAuditRepository());
    await service.createFirstAdmin(password: 'HotelGest1');

    for (var attempt = 0; attempt < 5; attempt++) {
      await service.login(username: 'admin', password: 'wrong');
    }

    final result =
        await service.login(username: 'admin', password: 'HotelGest1');
    expect(result.isLocked, isTrue);
  });

  test('session expires after inactivity', () {
    const policy = SessionTimeout(timeout: Duration(minutes: 15));
    final start = DateTime(2026, 1, 1, 10);

    expect(
        policy.isExpired(
            lastActivity: start, now: start.add(const Duration(minutes: 14))),
        isFalse);
    expect(
        policy.isExpired(
            lastActivity: start, now: start.add(const Duration(minutes: 15))),
        isTrue);
  });
}

class _FakeAuthRepository implements AuthRepository {
  StoredAuthUser? user;

  @override
  Future<bool> hasUsers() async => user != null;

  @override
  Future<void> createFirstAdmin(
      {required String username,
      required String displayName,
      required String passwordHash}) async {
    user = StoredAuthUser(
      id: 1,
      username: username,
      displayName: displayName,
      passwordHash: passwordHash,
      role: UserRole.administrator,
      permissions: {'*'},
      mustChangePassword: true,
      failedLoginCount: 0,
      lockedUntil: null,
    );
  }

  @override
  Future<StoredAuthUser?> findUser(String username) async =>
      user?.username == username ? user : null;

  @override
  Future<void> recordFailedLogin(int userId,
      {required int failedCount, required DateTime? lockedUntil}) async {
    user = StoredAuthUser(
      id: user!.id,
      username: user!.username,
      displayName: user!.displayName,
      passwordHash: user!.passwordHash,
      role: user!.role,
      permissions: user!.permissions,
      mustChangePassword: user!.mustChangePassword,
      failedLoginCount: failedCount,
      lockedUntil: lockedUntil,
    );
  }

  @override
  Future<void> recordSuccessfulLogin(int userId) async {}

  @override
  Future<void> changePassword(int userId, String passwordHash) async {}
}

class _FakeAuditRepository implements AuditRepository {
  final actions = <String>[];

  @override
  Future<void> record(
      {required int? userId,
      required String action,
      required String entityType,
      int? entityId}) async {
    actions.add(action);
  }
}

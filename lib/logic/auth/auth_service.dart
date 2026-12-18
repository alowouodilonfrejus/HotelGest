import 'auth_models.dart';
import 'password_service.dart';

class AuthService {
  AuthService({
    required AuthRepository repository,
    required AuditRepository auditRepository,
    PasswordService passwordService = const PasswordService(),
  })  : _repository = repository,
        _auditRepository = auditRepository,
        _passwordService = passwordService;

  static const maxFailedAttempts = 5;
  static const lockDuration = Duration(minutes: 15);

  final AuthRepository _repository;
  final AuditRepository _auditRepository;
  final PasswordService _passwordService;

  Future<bool> isFirstLaunch() async => !(await _repository.hasUsers());

  Future<void> createFirstAdmin({required String password}) async {
    final error = _passwordService.validate(password);
    if (error != null) throw ArgumentError(error);
    await _repository.createFirstAdmin(
      username: 'admin',
      displayName: 'Administrateur',
      passwordHash: _passwordService.hash(password),
    );
    await _auditRepository.record(
        userId: null, action: 'first_admin_created', entityType: 'user');
  }

  Future<LoginResult> login(
      {required String username, required String password}) async {
    final normalizedUsername = username.trim().toLowerCase();
    if (normalizedUsername.isEmpty || password.isEmpty) {
      return const LoginResult.failure(
          'Identifiant et mot de passe obligatoires.');
    }
    final stored = await _repository.findUser(normalizedUsername);
    if (stored == null) {
      await _auditRepository.record(
          userId: null, action: 'login_failed', entityType: 'user');
      return const LoginResult.failure(
          'Identifiant ou mot de passe incorrect.');
    }
    final now = DateTime.now();
    if (stored.lockedUntil != null && stored.lockedUntil!.isAfter(now)) {
      return const LoginResult.failure(
          'Compte temporairement bloqué. Réessayez plus tard.',
          isLocked: true);
    }
    if (!_passwordService.verify(password, stored.passwordHash)) {
      final failedCount = stored.failedLoginCount + 1;
      final lockedUntil =
          failedCount >= maxFailedAttempts ? now.add(lockDuration) : null;
      await _repository.recordFailedLogin(stored.id,
          failedCount: failedCount, lockedUntil: lockedUntil);
      await _auditRepository.record(
          userId: stored.id,
          action: 'login_failed',
          entityType: 'user',
          entityId: stored.id);
      if (lockedUntil != null) {
        return const LoginResult.failure(
            'Compte temporairement bloqué après trop d’échecs.',
            isLocked: true);
      }
      return const LoginResult.failure(
          'Identifiant ou mot de passe incorrect.');
    }
    await _repository.recordSuccessfulLogin(stored.id);
    await _auditRepository.record(
        userId: stored.id,
        action: 'login_succeeded',
        entityType: 'user',
        entityId: stored.id);
    return LoginResult.success(AuthUser(
      id: stored.id,
      username: stored.username,
      displayName: stored.displayName,
      role: stored.role,
      permissions: stored.permissions,
      mustChangePassword: stored.mustChangePassword,
    ));
  }

  Future<void> changePassword(
      {required AuthUser user, required String password}) async {
    final error = _passwordService.validate(password);
    if (error != null) throw ArgumentError(error);
    await _repository.changePassword(user.id, _passwordService.hash(password));
    await _auditRepository.record(
        userId: user.id,
        action: 'password_changed',
        entityType: 'user',
        entityId: user.id);
  }
}

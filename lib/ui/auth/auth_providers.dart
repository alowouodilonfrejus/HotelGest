import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth/auth_repository.dart';
import '../../data/database/app_database.dart';
import '../../logic/auth/auth_models.dart';
import '../../logic/auth/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  final database = ref.watch(databaseProvider);
  return AuthService(
    repository: DriftAuthRepository(database),
    auditRepository: DriftAuditRepository(database),
  );
});

final sessionProvider = StateProvider<AuthUser?>((ref) => null);
final lastActivityProvider = StateProvider<DateTime>((ref) => DateTime.now());

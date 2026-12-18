import 'dart:io';

import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';

class BackupService {
  const BackupService();

  Future<File> create(AuthUser user,
      {required String databasePath, required String destinationPath}) async {
    _ensureAdmin(user, 'backup.create');
    final source = File(databasePath);
    if (!await source.exists()) {
      throw const AppException('La base de données est introuvable.');
    }
    return source.copy(destinationPath);
  }

  Future<void> restore(AuthUser user,
      {required String backupPath, required String databasePath}) async {
    _ensureAdmin(user, 'backup.restore');
    final backup = File(backupPath);
    if (!await backup.exists()) {
      throw const AppException('La sauvegarde est introuvable.');
    }
    await backup.copy(databasePath);
  }

  void _ensureAdmin(AuthUser user, String permission) {
    if (!user.can(permission)) {
      throw const AppException(
          'Seul l’administrateur peut gérer les sauvegardes.');
    }
  }
}

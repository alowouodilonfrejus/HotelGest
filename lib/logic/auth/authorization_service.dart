import '../../core/errors/app_exception.dart';
import 'auth_models.dart';

class AuthorizationService {
  const AuthorizationService();

  void ensureCan(AuthUser user, String permission) {
    if (!user.can(permission)) {
      throw const AppException(
          'Vous n’avez pas les droits nécessaires pour cette opération.');
    }
  }
}

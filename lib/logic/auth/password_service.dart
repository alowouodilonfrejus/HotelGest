import 'package:bcrypt/bcrypt.dart';

class PasswordService {
  const PasswordService();

  String hash(String password) => BCrypt.hashpw(password, BCrypt.gensalt());

  bool verify(String password, String hash) => BCrypt.checkpw(password, hash);

  String? validate(String password) {
    if (password.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    if (!password.contains(RegExp('[A-Z]'))) {
      return 'Le mot de passe doit contenir une majuscule.';
    }
    if (!password.contains(RegExp('[0-9]'))) {
      return 'Le mot de passe doit contenir un chiffre.';
    }
    return null;
  }
}

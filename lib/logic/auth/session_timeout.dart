import 'auth_models.dart';

class SessionTimeout {
  const SessionTimeout({this.timeout = const Duration(minutes: 15)});

  final Duration timeout;

  bool isExpired({required DateTime lastActivity, required DateTime now}) =>
      now.difference(lastActivity) >= timeout;

  AuthUser touch(AuthUser user) => user;
}

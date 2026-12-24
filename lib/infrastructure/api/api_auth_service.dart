import 'api_client.dart';
import 'secure_session_store.dart';

class ApiUser {
  const ApiUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.hotelId,
    required this.roles,
  });

  final String id;
  final String username;
  final String displayName;
  final String hotelId;
  final List<String> roles;
}

class ApiLoginResult {
  const ApiLoginResult({required this.user, required this.expiresAt});

  final ApiUser user;
  final DateTime expiresAt;
}

class ApiAuthService {
  const ApiAuthService(this._client, this._store);

  final ApiClient _client;
  final SecureSessionStore _store;

  Future<ApiLoginResult> login({required String username, required String password}) async {
    final response = await _client.post<Map<String, dynamic>>('/auth/login', data: {
      'username': username,
      'password': password,
    });
    final body = response.data!;
    final token = body['access_token'] as String;
    final expiresAt = DateTime.parse(body['expires_at'] as String).toLocal();
    final user = body['user'] as Map<String, dynamic>;
    _client.setAccessToken(token);
    await _store.save(token: token, expiresAt: expiresAt);
    return ApiLoginResult(
      expiresAt: expiresAt,
      user: ApiUser(
        id: user['id'] as String,
        username: user['username'] as String,
        displayName: user['display_name'] as String,
        hotelId: user['hotel_id'] as String,
        roles: (user['roles'] as List<dynamic>).cast<String>(),
      ),
    );
  }

  Future<void> restoreSession() async {
    final token = await _store.readValidToken();
    _client.setAccessToken(token);
  }

  Future<void> logout() async {
    try {
      await _client.post<void>('/auth/logout');
    } finally {
      _client.setAccessToken(null);
      await _store.clear();
    }
  }
}

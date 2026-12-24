import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureSessionStore {
  const SecureSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'hotelgest.api.access_token';
  static const _expiryKey = 'hotelgest.api.expires_at';

  final FlutterSecureStorage _storage;

  Future<void> save({required String token, required DateTime expiresAt}) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _expiryKey, value: expiresAt.toIso8601String());
  }

  Future<String?> readValidToken() async {
    final token = await _storage.read(key: _tokenKey);
    final expiryValue = await _storage.read(key: _expiryKey);
    final expiry = expiryValue == null ? null : DateTime.tryParse(expiryValue);
    if (token == null || expiry == null || !expiry.isAfter(DateTime.now())) {
      await clear();
      return null;
    }
    return token;
  }

  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _expiryKey);
  }
}

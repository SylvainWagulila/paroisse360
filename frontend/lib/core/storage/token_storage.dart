import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction du stockage sécurisé du token d'authentification.
abstract interface class TokenStorage {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<void> clearToken();
}

/// Implémentation basée sur le Keychain (iOS) / Keystore (Android).
///
/// Le token n'est jamais stocké dans SharedPreferences.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'paroisse360_auth_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}

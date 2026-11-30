import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction du stockage sécurisé du token d'authentification.
abstract interface class TokenStorage {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<void> clearToken();

  Future<bool> hasToken();
}

/// Implémentation basée sur le Keychain (iOS) / Keystore (Android).
///
/// Le token n'est jamais stocké dans SharedPreferences. Sur Android,
/// `flutter_secure_storage` utilise le Keystore et un chiffrement AES-GCM.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String tokenKey = 'paroisse360_auth_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() => _storage.read(key: tokenKey);

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: tokenKey, value: token);

  @override
  Future<void> clearToken() => _storage.delete(key: tokenKey);

  @override
  Future<bool> hasToken() async {
    final token = await readToken();
    return token != null && token.trim().isNotEmpty;
  }
}

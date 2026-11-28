import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Configuration centralisée de l'application.
///
/// Les valeurs peuvent être fournies, par ordre de priorité :
/// 1. `--dart-define=API_BASE_URL=...` (build/flavor) ;
/// 2. le fichier `.env` (non versionné) ;
/// 3. les valeurs par défaut adaptées au développement local.
abstract final class AppConfig {
  static const String _defaultApiBaseUrl = 'http://10.0.2.2:8000/api/v1';
  static const String _compileTimeApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static String _apiBaseUrl = _defaultApiBaseUrl;

  static String get apiBaseUrl => _apiBaseUrl;

  static String get environment => _env('APP_ENV', 'local');

  static bool get isDebug => environment != 'production';

  static Duration get connectTimeout => Duration(
    milliseconds: int.tryParse(_env('API_CONNECT_TIMEOUT_MS', '15000')) ?? 15000,
  );

  static Duration get receiveTimeout => Duration(
    milliseconds: int.tryParse(_env('API_RECEIVE_TIMEOUT_MS', '20000')) ?? 20000,
  );

  static Duration get sendTimeout => Duration(
    milliseconds: int.tryParse(_env('API_SEND_TIMEOUT_MS', '20000')) ?? 20000,
  );

  /// Charge le fichier `.env` s'il est présent.
  ///
  /// Le chargement est volontairement tolérant : l'application reste
  /// démarrable avec les valeurs par défaut si le fichier est absent.
  static Future<void> load() async {
    await dotenv.load(fileName: '.env', isOptional: true);

    final configured = _compileTimeApiBaseUrl.isNotEmpty
        ? _compileTimeApiBaseUrl
        : _env('API_BASE_URL', _defaultApiBaseUrl);

    _apiBaseUrl = _normalizeBaseUrl(configured);
  }

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return _defaultApiBaseUrl;
    }

    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static String _env(String key, String fallback) {
    if (!dotenv.isInitialized) {
      return fallback;
    }

    final value = dotenv.env[key];
    return value == null || value.trim().isEmpty ? fallback : value;
  }
}

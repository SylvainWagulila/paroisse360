import 'package:dio/dio.dart';

import '../../storage/token_storage.dart';

/// Ajoute automatiquement le token Bearer aux requêtes protégées.
///
/// Le token est lu dans le stockage sécurisé à chaque requête afin de
/// fonctionner aussi bien après un login qu'après une déconnexion.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage);

  final TokenStorage _tokenStorage;

  /// Endpoints publics qui ne doivent jamais recevoir le token.
  static const Set<String> _publicPaths = {
    '/auth/login',
    '/api/v1/auth/login',
    '/health',
    '/api/v1/health',
  };

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isPublic = _publicPaths.contains(options.path);

    if (isPublic) {
      handler.next(options);
      return;
    }

    final alreadyHasAuthorization = options.headers.keys.any(
      (key) => key.toLowerCase() == 'authorization',
    );

    if (!alreadyHasAuthorization) {
      try {
        final token = await _tokenStorage.readToken();

        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      } on Exception {
        // Une erreur de stockage ne doit pas bloquer la requête : elle partira
        // sans token et le backend répondra 401 si l'endpoint est protégé.
      }
    }

    handler.next(options);
  }
}

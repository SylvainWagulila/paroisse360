import 'package:dio/dio.dart';

import '../../storage/token_storage.dart';

/// Ajoute automatiquement le token Bearer aux requêtes protégées.
///
/// Le token est lu dans le stockage sécurisé à chaque requête afin de
/// fonctionner aussi bien après un login qu'après une déconnexion.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage);

  final TokenStorage _tokenStorage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _tokenStorage.readToken();

      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } on Exception {
      // Une erreur de stockage ne doit pas bloquer la requête : elle partira
      // sans token et le backend répondra 401 si l'endpoint est protégé.
    }

    handler.next(options);
  }
}

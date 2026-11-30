import 'package:dio/dio.dart';

/// Détecte les réponses `401 Unauthorized` sur les requêtes authentifiées.
///
/// - Le login public (`/auth/login`) est exclu : un identifiant incorrect ne
///   doit pas invalider une éventuelle session existante.
/// - Seules les requêtes portant un header `Authorization` sont concernées.
/// - Le callback ne déclenche aucune requête réseau : il notifie uniquement
///   la couche d'authentification pour purger la session locale.
class UnauthorizedInterceptor extends Interceptor {
  UnauthorizedInterceptor({required this.onUnauthorized});

  final void Function() onUnauthorized;

  static const Set<String> _publicAuthPaths = {
    '/auth/login',
    '/api/v1/auth/login',
  };

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode;
    final request = err.requestOptions;
    final hasAuthorization = request.headers.keys.any(
      (key) => key.toLowerCase() == 'authorization',
    );
    final isPublicAuthRequest =
        _publicAuthPaths.contains(request.path) ||
        request.path.endsWith('/auth/login');

    if (statusCode == 401 && hasAuthorization && !isPublicAuthRequest) {
      onUnauthorized();
    }

    handler.next(err);
  }
}

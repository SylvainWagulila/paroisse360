import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/interceptors/unauthorized_interceptor.dart';

DioException _error({
  required String path,
  required int statusCode,
  bool withAuthorization = true,
}) {
  final options = RequestOptions(
    path: path,
    headers: withAuthorization
        ? {'Authorization': 'Bearer token'}
        : <String, dynamic>{},
  );

  return DioException(
    requestOptions: options,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
    ),
    type: DioExceptionType.badResponse,
  );
}

/// Expose et absorbe la complétion du handler Dio pour éviter une erreur
/// asynchrone non écoutée dans les tests.
class _TestErrorHandler extends ErrorInterceptorHandler {
  Future<void> get settled =>
      future.then<void>((_) {}, onError: (Object _, StackTrace _) {});
}

void main() {
  group('UnauthorizedInterceptor', () {
    test('déclenche le callback sur 401 authentifié', () async {
      var calls = 0;
      final interceptor = UnauthorizedInterceptor(
        onUnauthorized: () => calls++,
      );
      final handler = _TestErrorHandler();
      final settled = handler.settled;

      interceptor.onError(_error(path: '/auth/me', statusCode: 401), handler);
      await settled;

      expect(calls, 1);
    });

    test('ignore un 401 sans header Authorization', () async {
      var calls = 0;
      final interceptor = UnauthorizedInterceptor(
        onUnauthorized: () => calls++,
      );
      final handler = _TestErrorHandler();
      final settled = handler.settled;

      interceptor.onError(
        _error(path: '/auth/me', statusCode: 401, withAuthorization: false),
        handler,
      );
      await settled;

      expect(calls, 0);
    });

    test('ignore le 401 du login public', () async {
      var calls = 0;
      final interceptor = UnauthorizedInterceptor(
        onUnauthorized: () => calls++,
      );
      final handler = _TestErrorHandler();
      final settled = handler.settled;

      interceptor.onError(
        _error(path: '/auth/login', statusCode: 401),
        handler,
      );
      await settled;

      expect(calls, 0);
    });

    test('ignore un 403 : la session n’est pas expirée', () async {
      var calls = 0;
      final interceptor = UnauthorizedInterceptor(
        onUnauthorized: () => calls++,
      );
      final handler = _TestErrorHandler();
      final settled = handler.settled;

      interceptor.onError(_error(path: '/members', statusCode: 403), handler);
      await settled;

      expect(calls, 0);
    });
  });
}

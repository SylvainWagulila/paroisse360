import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/interceptors/auth_interceptor.dart';

import '../../../helpers/auth_test_doubles.dart';

void main() {
  group('AuthInterceptor', () {
    test('ajoute le token Bearer aux requêtes protégées', () async {
      final storage = FakeTokenStorage(token: 'token-123');
      final interceptor = AuthInterceptor(storage);
      final options = RequestOptions(path: '/auth/me');

      await interceptor.onRequest(options, RequestInterceptorHandler());

      expect(options.headers['Authorization'], 'Bearer token-123');
      expect(storage.readCount, 1);
    });

    test('ne lit pas le stockage pour les endpoints publics', () async {
      final storage = FakeTokenStorage(token: 'token-123');
      final interceptor = AuthInterceptor(storage);
      final options = RequestOptions(path: '/auth/login');

      await interceptor.onRequest(options, RequestInterceptorHandler());

      expect(options.headers.containsKey('Authorization'), isFalse);
      expect(storage.readCount, 0);
    });

    test('ne remplace pas un header Authorization existant', () async {
      final storage = FakeTokenStorage(token: 'token-123');
      final interceptor = AuthInterceptor(storage);
      final options = RequestOptions(
        path: '/auth/me',
        headers: {'Authorization': 'Bearer existing'},
      );

      await interceptor.onRequest(options, RequestInterceptorHandler());

      expect(options.headers['Authorization'], 'Bearer existing');
      expect(storage.readCount, 0);
    });

    test('laisse la requête partir sans token si le stockage échoue', () async {
      final storage = FakeTokenStorage(token: 'token-123')..failRead = true;
      final interceptor = AuthInterceptor(storage);
      final options = RequestOptions(path: '/auth/me');

      await interceptor.onRequest(options, RequestInterceptorHandler());

      expect(options.headers.containsKey('Authorization'), isFalse);
    });
  });
}

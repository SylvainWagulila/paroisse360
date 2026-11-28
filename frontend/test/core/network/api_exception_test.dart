import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';

void main() {
  group('ApiException.fromDioException', () {
    test('convertit une erreur 422 avec erreurs de validation', () {
      final exception = DioException(
        requestOptions: RequestOptions(path: '/members'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/members'),
          statusCode: 422,
          data: {
            'success': false,
            'message': 'Les données fournies sont invalides.',
            'code': 'VALIDATION_ERROR',
            'errors': {
              'first_name': ['Le prénom est obligatoire.'],
            },
          },
        ),
        type: DioExceptionType.badResponse,
      );

      final apiException = ApiException.fromDioException(exception);

      expect(apiException.statusCode, 422);
      expect(apiException.code, 'VALIDATION_ERROR');
      expect(apiException.isValidationError, isTrue);
      expect(
        apiException.validationErrors?['first_name'],
        ['Le prénom est obligatoire.'],
      );
    });

    test('convertit une erreur 401', () {
      final exception = DioException(
        requestOptions: RequestOptions(path: '/auth/me'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/auth/me'),
          statusCode: 401,
          data: {
            'success': false,
            'message': 'Authentification requise.',
            'code': 'UNAUTHENTICATED',
          },
        ),
        type: DioExceptionType.badResponse,
      );

      final apiException = ApiException.fromDioException(exception);

      expect(apiException.isUnauthorized, isTrue);
      expect(apiException.message, 'Authentification requise.');
    });

    test('convertit une erreur de connexion en message utilisateur', () {
      final exception = DioException(
        requestOptions: RequestOptions(path: '/health'),
        type: DioExceptionType.connectionError,
      );

      final apiException = ApiException.fromDioException(exception);

      expect(apiException.code, 'NETWORK_ERROR');
      expect(apiException.statusCode, isNull);
    });
  });
}

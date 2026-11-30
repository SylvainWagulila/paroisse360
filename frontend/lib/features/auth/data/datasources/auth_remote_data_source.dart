import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/exceptions/auth_failure.dart';
import '../models/auth_session.dart';
import '../models/auth_user.dart';

/// Appels HTTP du module d'authentification.
///
/// Les endpoints et payloads respectent `docs/api/api-contract.md` et
/// l'implémentation backend de la Phase 4A.
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/auth/login',
        data: {'email': email, 'password': password},
      );

      return AuthSession.fromApiResponse(response.data);
    } on DioException catch (exception) {
      throw AuthFailure.fromApiException(
        ApiException.fromDioException(exception),
      );
    } on FormatException {
      throw AuthFailure.malformedResponse();
    }
  }

  Future<AuthUser> me() async {
    try {
      final response = await _dio.get<dynamic>('/auth/me');
      final body = response.data;

      if (body is! Map || body['data'] is! Map) {
        throw const FormatException('Champ data absent de la réponse API.');
      }

      return AuthUser.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (exception) {
      throw AuthFailure.fromApiException(
        ApiException.fromDioException(exception),
      );
    } on FormatException {
      throw AuthFailure.malformedResponse();
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post<dynamic>('/auth/logout');
    } on DioException catch (exception) {
      throw AuthFailure.fromApiException(
        ApiException.fromDioException(exception),
      );
    }
  }
}

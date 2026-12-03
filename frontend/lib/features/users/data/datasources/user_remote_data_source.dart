import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/user_model.dart';

/// Source de données HTTP de l'administration des utilisateurs.
///
/// Appelle uniquement les endpoints `/users` de la Phase 11A. Le token Bearer
/// est injecté par l'[AuthInterceptor] déjà configuré sur le client Dio unique.
class UserRemoteDataSource {
  UserRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _basePath = '/users';

  /// Liste paginée avec recherche et filtres.
  Future<UserPage> list(UserListParams params) async {
    try {
      final response = await _dio.get<dynamic>(
        _basePath,
        queryParameters: params.toQueryParameters(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Réponse de liste invalide.');
      }
      return UserPage.fromJson(body);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Catalogue des rôles et affectations autorisées.
  Future<List<UserRoleOption>> roles() async {
    try {
      final response = await _dio.get<dynamic>('$_basePath/roles');
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Réponse de rôles invalide.');
      }
      return UserRoleOption.listFromResponse(body);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Détails d'un compte utilisateur.
  Future<UserModel> show(int id) async {
    try {
      final response = await _dio.get<dynamic>('$_basePath/$id');
      return _parseUser(response.data, 'détail');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Crée un compte utilisateur et lui attribue des rôles autorisés.
  Future<UserModel> create(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post<dynamic>(_basePath, data: data);
      return _parseUser(response.data, 'création');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Met à jour les informations d'un compte.
  Future<UserModel> update(int id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put<dynamic>('$_basePath/$id', data: data);
      return _parseUser(response.data, 'mise à jour');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Remplace les rôles d'un utilisateur.
  Future<UserModel> updateRoles(int id, List<String> roles) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_basePath/$id/roles',
        data: {'roles': roles},
      );
      return _parseUser(response.data, 'attribution des rôles');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Active ou désactive un compte.
  Future<UserModel> updateStatus(int id, {required bool isActive}) async {
    try {
      final response = await _dio.patch<dynamic>(
        '$_basePath/$id/status',
        data: {'is_active': isActive},
      );
      return _parseUser(response.data, 'changement de statut');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  UserModel _parseUser(dynamic body, String operation) {
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw FormatException('Réponse de $operation invalide.');
    }
    return UserModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}

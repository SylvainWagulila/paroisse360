import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/member_model.dart';

/// Source de données HTTP du module Membres.
///
/// Appelle uniquement les endpoints `/members` définis en Phase 5A.
/// Le token Bearer est injecté par [AuthInterceptor] déjà configuré sur Dio.
class MemberRemoteDataSource {
  MemberRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _basePath = '/members';

  /// Liste paginée avec recherche et filtres.
  Future<MemberPage> list(MemberListParams params) async {
    try {
      final response = await _dio.get<dynamic>(
        _basePath,
        queryParameters: params.toQueryParameters(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Réponse de liste invalide.');
      }
      return MemberPage.fromJson(body);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Fiche détaillée d'un fidèle.
  Future<MemberModel> show(int id) async {
    try {
      final response = await _dio.get<dynamic>('$_basePath/$id');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de détail invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Crée un nouveau fidèle.
  Future<MemberModel> create(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post<dynamic>(_basePath, data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de création invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Met à jour un fidèle existant.
  Future<MemberModel> update(int id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put<dynamic>('$_basePath/$id', data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de mise à jour invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Archive un fidèle (sans suppression physique).
  Future<MemberModel> archive(int id, {String? reason}) async {
    try {
      final response = await _dio.post<dynamic>(
        '$_basePath/$id/archive',
        data: reason != null ? {'reason': reason} : {},
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse d\'archivage invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Restaure un fidèle archivé.
  Future<MemberModel> restore(int id) async {
    try {
      final response = await _dio.post<dynamic>('$_basePath/$id/restore');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de restauration invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }
}


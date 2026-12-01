import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/contribution_model.dart';

/// Source de données HTTP du module Contributions.
///
/// Consomme les endpoints `/contributions` implémentés en Phase 7A.
/// Le token Bearer est injecté par [AuthInterceptor] déjà configuré sur Dio.
class ContributionRemoteDataSource {
  ContributionRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _basePath = '/contributions';

  /// Liste paginée avec recherche, filtres et tri.
  Future<ContributionPage> list(ContributionListParams params) async {
    try {
      final response = await _dio.get<dynamic>(
        _basePath,
        queryParameters: params.toQueryParameters(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Réponse de liste invalide.');
      }
      return ContributionPage.fromJson(body);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Détails d'une contribution.
  Future<ContributionModel> show(int id) async {
    try {
      final response = await _dio.get<dynamic>('$_basePath/$id');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de détail invalide.');
      }
      return ContributionModel.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Enregistre une nouvelle contribution.
  Future<ContributionModel> create(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post<dynamic>(_basePath, data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de création invalide.');
      }
      return ContributionModel.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Met à jour une contribution active (non annulée).
  Future<ContributionModel> update(int id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put<dynamic>('$_basePath/$id', data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de mise à jour invalide.');
      }
      return ContributionModel.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Annule une contribution avec motif obligatoire, sans suppression physique.
  Future<ContributionModel> cancel(int id, {required String reason}) async {
    try {
      final response = await _dio.post<dynamic>(
        '$_basePath/$id/cancel',
        data: {'reason': reason},
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse d\'annulation invalide.');
      }
      return ContributionModel.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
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


import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/expense_model.dart';

/// Source de données HTTP du module Dépenses.
///
/// Consomme les endpoints `/expenses` implémentés en Phase 8A.
/// Le token Bearer est injecté par [AuthInterceptor] déjà configuré sur Dio.
class ExpenseRemoteDataSource {
  ExpenseRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _basePath = '/expenses';

  /// Liste paginée avec recherche, filtres et tri.
  Future<ExpensePage> list(ExpenseListParams params) async {
    try {
      final response = await _dio.get<dynamic>(
        _basePath,
        queryParameters: params.toQueryParameters(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Réponse de liste invalide.');
      }
      return ExpensePage.fromJson(body);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Détails d'une dépense.
  Future<ExpenseModel> show(int id) async {
    try {
      final response = await _dio.get<dynamic>('$_basePath/$id');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de détail invalide.');
      }
      return ExpenseModel.fromJson(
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

  /// Enregistre une nouvelle dépense.
  Future<ExpenseModel> create(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post<dynamic>(_basePath, data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de création invalide.');
      }
      return ExpenseModel.fromJson(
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

  /// Met à jour une dépense active (non annulée).
  Future<ExpenseModel> update(int id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put<dynamic>('$_basePath/$id', data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de mise à jour invalide.');
      }
      return ExpenseModel.fromJson(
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

  /// Annule une dépense avec motif obligatoire, sans suppression physique.
  Future<ExpenseModel> cancel(int id, {required String reason}) async {
    try {
      final response = await _dio.post<dynamic>(
        '$_basePath/$id/cancel',
        data: {'reason': reason},
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse d\'annulation invalide.');
      }
      return ExpenseModel.fromJson(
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


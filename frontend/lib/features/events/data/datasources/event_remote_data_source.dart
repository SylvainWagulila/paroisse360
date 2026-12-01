import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/event_model.dart';

/// Source de données HTTP du module Événements.
///
/// Consomme les endpoints `/events` implémentés en Phase 6A.
/// Le token Bearer est injecté par [AuthInterceptor] déjà configuré sur Dio.
class EventRemoteDataSource {
  EventRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _basePath = '/events';

  /// Liste paginée avec recherche, filtres et tri.
  Future<EventPage> list(EventListParams params) async {
    try {
      final response = await _dio.get<dynamic>(
        _basePath,
        queryParameters: params.toQueryParameters(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Réponse de liste invalide.');
      }
      return EventPage.fromJson(body);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Détails d'un événement.
  Future<EventModel> show(int id) async {
    try {
      final response = await _dio.get<dynamic>('$_basePath/$id');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de détail invalide.');
      }
      return EventModel.fromJson(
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

  /// Crée un nouvel événement.
  Future<EventModel> create(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post<dynamic>(_basePath, data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de création invalide.');
      }
      return EventModel.fromJson(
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

  /// Met à jour un événement non annulé.
  Future<EventModel> update(int id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put<dynamic>('$_basePath/$id', data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de mise à jour invalide.');
      }
      return EventModel.fromJson(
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

  /// Annule un événement sans suppression physique.
  Future<EventModel> cancel(int id, {String? reason}) async {
    try {
      final response = await _dio.post<dynamic>(
        '$_basePath/$id/cancel',
        data: reason != null && reason.isNotEmpty ? {'reason': reason} : {},
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse d\'annulation invalide.');
      }
      return EventModel.fromJson(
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


import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/dashboard_model.dart';

/// Source de données HTTP du module Dashboard (Phase 9B / 9C).
///
/// Consomme les endpoints `/dashboard/summary`, `/dashboard/charts`,
/// `/dashboard/recent-activities` et `/dashboard/upcoming-events`.
class DashboardRemoteDataSource {
  DashboardRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _basePath = '/dashboard';

  Future<DashboardSummaryModel> summary(DashboardFilterParams params) async {
    return _getAndParse(
      path: '$_basePath/summary',
      queryParameters: params.toQueryParameters(),
      parser: DashboardSummaryModel.fromJson,
    );
  }

  Future<DashboardChartsModel> charts(
    DashboardFilterParams params, {
    String? groupBy,
  }) async {
    return _getAndParse(
      path: '$_basePath/charts',
      queryParameters: params.toQueryParameters(
        groupBy: groupBy ?? params.recommendedGroupBy,
      ),
      parser: DashboardChartsModel.fromJson,
    );
  }

  Future<DashboardRecentActivitiesModel> recentActivities({
    int limit = 5,
  }) async {
    return _getAndParse(
      path: '$_basePath/recent-activities',
      queryParameters: {'limit': limit},
      parser: DashboardRecentActivitiesModel.fromJson,
    );
  }

  Future<DashboardUpcomingEventsModel> upcomingEvents({int limit = 5}) async {
    return _getAndParse(
      path: '$_basePath/upcoming-events',
      queryParameters: {'limit': limit},
      parser: DashboardUpcomingEventsModel.fromJson,
    );
  }

  Future<T> _getAndParse<T>({
    required String path,
    required Map<String, dynamic> queryParameters,
    required T Function(Map<String, dynamic> data) parser,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse Dashboard invalide.');
      }
      return parser(Map<String, dynamic>.from(body['data'] as Map));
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


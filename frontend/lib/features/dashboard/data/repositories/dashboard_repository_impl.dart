import '../datasources/dashboard_remote_data_source.dart';
import '../models/dashboard_model.dart';

/// Repository du module Dashboard.
///
/// Interface permettant de substituer la source de données réelle par un mock
/// dans les tests unitaires et widgets.
abstract interface class DashboardRepository {
  Future<DashboardSummaryModel> summary(DashboardFilterParams params);
  Future<DashboardChartsModel> charts(
    DashboardFilterParams params, {
    String? groupBy,
  });
  Future<DashboardRecentActivitiesModel> recentActivities({int limit = 5});
  Future<DashboardUpcomingEventsModel> upcomingEvents({int limit = 5});
}

/// Implémentation concrète utilisant [DashboardRemoteDataSource].
class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(this._dataSource);

  final DashboardRemoteDataSource _dataSource;

  @override
  Future<DashboardSummaryModel> summary(DashboardFilterParams params) =>
      _dataSource.summary(params);

  @override
  Future<DashboardChartsModel> charts(
    DashboardFilterParams params, {
    String? groupBy,
  }) =>
      _dataSource.charts(params, groupBy: groupBy);

  @override
  Future<DashboardRecentActivitiesModel> recentActivities({int limit = 5}) =>
      _dataSource.recentActivities(limit: limit);

  @override
  Future<DashboardUpcomingEventsModel> upcomingEvents({int limit = 5}) =>
      _dataSource.upcomingEvents(limit: limit);
}


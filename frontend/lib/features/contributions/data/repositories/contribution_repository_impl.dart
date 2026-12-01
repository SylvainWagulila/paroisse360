import '../datasources/contribution_remote_data_source.dart';
import '../models/contribution_model.dart';

/// Repository du module Contributions.
///
/// Interface permettant de substituer la source de données réelle par un mock
/// dans les tests unitaires et widgets.
abstract interface class ContributionRepository {
  Future<ContributionPage> list(ContributionListParams params);
  Future<ContributionModel> show(int id);
  Future<ContributionModel> create(Map<String, dynamic> data);
  Future<ContributionModel> update(int id, Map<String, dynamic> data);
  Future<ContributionModel> cancel(int id, {required String reason});
}

/// Implémentation concrète utilisant [ContributionRemoteDataSource].
class ContributionRepositoryImpl implements ContributionRepository {
  ContributionRepositoryImpl(this._dataSource);

  final ContributionRemoteDataSource _dataSource;

  @override
  Future<ContributionPage> list(ContributionListParams params) =>
      _dataSource.list(params);

  @override
  Future<ContributionModel> show(int id) => _dataSource.show(id);

  @override
  Future<ContributionModel> create(Map<String, dynamic> data) =>
      _dataSource.create(data);

  @override
  Future<ContributionModel> update(int id, Map<String, dynamic> data) =>
      _dataSource.update(id, data);

  @override
  Future<ContributionModel> cancel(int id, {required String reason}) =>
      _dataSource.cancel(id, reason: reason);
}


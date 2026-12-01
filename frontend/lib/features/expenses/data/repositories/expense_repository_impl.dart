import '../datasources/expense_remote_data_source.dart';
import '../models/expense_model.dart';

/// Repository du module Dépenses.
///
/// Interface permettant de substituer la source de données réelle par un mock
/// dans les tests unitaires et widgets.
abstract interface class ExpenseRepository {
  Future<ExpensePage> list(ExpenseListParams params);
  Future<ExpenseModel> show(int id);
  Future<ExpenseModel> create(Map<String, dynamic> data);
  Future<ExpenseModel> update(int id, Map<String, dynamic> data);
  Future<ExpenseModel> cancel(int id, {required String reason});
}

/// Implémentation concrète utilisant [ExpenseRemoteDataSource].
class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl(this._dataSource);

  final ExpenseRemoteDataSource _dataSource;

  @override
  Future<ExpensePage> list(ExpenseListParams params) => _dataSource.list(params);

  @override
  Future<ExpenseModel> show(int id) => _dataSource.show(id);

  @override
  Future<ExpenseModel> create(Map<String, dynamic> data) =>
      _dataSource.create(data);

  @override
  Future<ExpenseModel> update(int id, Map<String, dynamic> data) =>
      _dataSource.update(id, data);

  @override
  Future<ExpenseModel> cancel(int id, {required String reason}) =>
      _dataSource.cancel(id, reason: reason);
}


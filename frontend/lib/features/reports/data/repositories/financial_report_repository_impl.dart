import '../datasources/financial_report_remote_data_source.dart';
import '../models/financial_report_model.dart';

/// Repository du module Rapports financiers.
///
/// Interface permettant de substituer la source réelle par un double de test.
abstract interface class FinancialReportRepository {
  Future<FinancialReportDocument> generate(FinancialReportRequest request);
}

/// Implémentation concrète utilisant [FinancialReportRemoteDataSource].
class FinancialReportRepositoryImpl implements FinancialReportRepository {
  FinancialReportRepositoryImpl(this._dataSource);

  final FinancialReportRemoteDataSource _dataSource;

  @override
  Future<FinancialReportDocument> generate(FinancialReportRequest request) =>
      _dataSource.generate(request);
}

import '../../data/models/financial_report_model.dart';

/// Résultat d'une action système (ouverture / partage) sur un PDF.
enum ReportFileActionStatus { success, dismissed, unavailable, failure }

/// Résultat normalisé d'une action fichier, indépendant des plugins natifs.
class ReportFileActionResult {
  const ReportFileActionResult({required this.status, this.message});

  const ReportFileActionResult.success()
    : status = ReportFileActionStatus.success,
      message = null;

  const ReportFileActionResult.dismissed()
    : status = ReportFileActionStatus.dismissed,
      message = null;

  const ReportFileActionResult.unavailable(String this.message)
    : status = ReportFileActionStatus.unavailable;

  const ReportFileActionResult.failure(String this.message)
    : status = ReportFileActionStatus.failure;

  final ReportFileActionStatus status;
  final String? message;

  bool get isFailure =>
      status == ReportFileActionStatus.failure ||
      status == ReportFileActionStatus.unavailable;
}

/// Abstraction du stockage et des actions natives sur le PDF.
///
/// Permet de tester le contrôleur sans dépendre de `path_provider`,
/// `share_plus` ou `open_filex`.
abstract interface class ReportFileService {
  /// Enregistre le document dans l'espace privé de l'application.
  Future<SavedFinancialReport> save(FinancialReportDocument document);

  /// Ouvre le fichier avec l'application native adaptée.
  Future<ReportFileActionResult> open(SavedFinancialReport file);

  /// Ouvre la feuille de partage native Android avec le vrai fichier PDF.
  Future<ReportFileActionResult> share(SavedFinancialReport file);
}

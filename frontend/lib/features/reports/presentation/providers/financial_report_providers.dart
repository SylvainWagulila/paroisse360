import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/datasources/financial_report_remote_data_source.dart';
import '../../data/models/financial_report_model.dart';
import '../../data/repositories/financial_report_repository_impl.dart';
import '../../data/services/device_report_file_service.dart';
import '../../domain/services/report_file_service.dart';
import '../state/financial_report_state.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

final financialReportRemoteDataSourceProvider =
    Provider<FinancialReportRemoteDataSource>((ref) {
      return FinancialReportRemoteDataSource(ref.watch(dioProvider));
    });

final financialReportRepositoryProvider = Provider<FinancialReportRepository>((
  ref,
) {
  return FinancialReportRepositoryImpl(
    ref.watch(financialReportRemoteDataSourceProvider),
  );
});

final reportFileServiceProvider = Provider<ReportFileService>((ref) {
  return DeviceReportFileService();
});

// ─── Contrôleur ──────────────────────────────────────────────────────────────

/// Contrôleur de génération, d'enregistrement, d'ouverture et de partage du
/// rapport financier PDF.
class FinancialReportController extends Notifier<FinancialReportState> {
  static const String _storageErrorMessage =
      'Le PDF a été généré mais n\'a pas pu être enregistré sur l\'appareil. '
      'Vous pouvez réessayer.';

  bool _disposed = false;

  @override
  FinancialReportState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
    });
    return const FinancialReportState.initial();
  }

  /// Génère le PDF puis l'enregistre automatiquement dans l'espace privé.
  Future<bool> generate(FinancialReportRequest request) async {
    if (_disposed || state.isGenerating) return false;

    final requestError = request.validationMessage;
    if (requestError != null) {
      state = FinancialReportState(error: requestError);
      return false;
    }

    state = const FinancialReportState(isGenerating: true);

    try {
      final document = await ref
          .read(financialReportRepositoryProvider)
          .generate(request);
      if (_disposed) return false;

      SavedFinancialReport? savedFile;
      String? storageError;

      try {
        savedFile = await ref.read(reportFileServiceProvider).save(document);
      } on Object {
        storageError = _storageErrorMessage;
      }
      if (_disposed) return false;

      state = FinancialReportState(
        document: document,
        savedFile: savedFile,
        storageError: storageError,
      );
      return true;
    } on ApiException catch (error) {
      if (_disposed) return false;
      state = FinancialReportState(
        error: error.message,
        validationErrors: error.validationErrors,
        isForbidden: error.statusCode == 403,
      );
      return false;
    } on Exception {
      if (_disposed) return false;
      state = const FinancialReportState(
        error: 'La génération du rapport a échoué. Réessayez.',
      );
      return false;
    }
  }

  /// Réessaie l'enregistrement du PDF déjà généré.
  Future<bool> retrySave() async {
    if (_disposed || state.document == null || state.isGenerating) return false;
    if (state.savedFile != null) return true;

    state = state.copyWith(isGenerating: true, clearStorageError: true);
    try {
      final saved = await ref
          .read(reportFileServiceProvider)
          .save(state.document!);
      if (_disposed) return false;
      state = state.copyWith(
        isGenerating: false,
        savedFile: saved,
        clearStorageError: true,
      );
      return true;
    } on Object {
      if (_disposed) return false;
      state = state.copyWith(
        isGenerating: false,
        storageError: _storageErrorMessage,
      );
      return false;
    }
  }

  /// Ouvre le PDF avec l'application native adaptée.
  Future<ReportFileActionResult?> openDocument() async {
    if (_disposed || state.document == null || state.isBusy) return null;

    final file = await _ensureSaved();
    if (file == null) {
      return const ReportFileActionResult.failure(
        'Le PDF n\'a pas pu être enregistré sur l\'appareil.',
      );
    }

    state = state.copyWith(isOpening: true);
    final result = await ref.read(reportFileServiceProvider).open(file);
    if (_disposed) return result;
    state = state.copyWith(isOpening: false);
    return result;
  }

  /// Partage le vrai fichier PDF via la feuille de partage Android.
  Future<ReportFileActionResult?> shareDocument() async {
    if (_disposed || state.document == null || state.isBusy) return null;

    final file = await _ensureSaved();
    if (file == null) {
      return const ReportFileActionResult.failure(
        'Le PDF n\'a pas pu être enregistré sur l\'appareil.',
      );
    }

    state = state.copyWith(isSharing: true);
    final result = await ref.read(reportFileServiceProvider).share(file);
    if (_disposed) return result;
    state = state.copyWith(isSharing: false);
    return result;
  }

  /// Efface les erreurs de génération sans toucher au document produit.
  void clearErrors() {
    if (_disposed) return;
    if (state.error == null && state.validationErrors == null) return;
    state = state.copyWith(clearError: true, clearValidationErrors: true);
  }

  /// Réinitialise l'écran pour générer un nouveau rapport.
  void reset() {
    if (_disposed) return;
    state = const FinancialReportState.initial();
  }

  Future<SavedFinancialReport?> _ensureSaved() async {
    final existing = state.savedFile;
    if (existing != null) return existing;

    final document = state.document;
    if (document == null) return null;

    try {
      final saved = await ref.read(reportFileServiceProvider).save(document);
      if (_disposed) return null;
      state = state.copyWith(savedFile: saved, clearStorageError: true);
      return saved;
    } on Object {
      if (_disposed) return null;
      state = state.copyWith(storageError: _storageErrorMessage);
      return null;
    }
  }
}

final financialReportControllerProvider =
    NotifierProvider<FinancialReportController, FinancialReportState>(
      FinancialReportController.new,
    );

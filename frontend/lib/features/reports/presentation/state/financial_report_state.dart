import 'package:flutter/foundation.dart';

import '../../data/models/financial_report_model.dart';

/// État de l'écran de génération du rapport financier.
@immutable
class FinancialReportState {
  const FinancialReportState({
    this.isGenerating = false,
    this.document,
    this.savedFile,
    this.error,
    this.validationErrors,
    this.isForbidden = false,
    this.isOpening = false,
    this.isSharing = false,
    this.storageError,
  });

  const FinancialReportState.initial()
    : isGenerating = false,
      document = null,
      savedFile = null,
      error = null,
      validationErrors = null,
      isForbidden = false,
      isOpening = false,
      isSharing = false,
      storageError = null;

  final bool isGenerating;
  final FinancialReportDocument? document;
  final SavedFinancialReport? savedFile;
  final String? error;
  final Map<String, List<String>>? validationErrors;
  final bool isForbidden;
  final bool isOpening;
  final bool isSharing;
  final String? storageError;

  bool get hasDocument => document != null;

  bool get isBusy => isGenerating || isOpening || isSharing;

  bool get hasFieldErrors =>
      validationErrors != null && validationErrors!.isNotEmpty;

  /// Messages compréhensibles des erreurs 422, dans l'ordre du backend.
  List<String> get validationMessages {
    final errors = validationErrors;
    if (errors == null) return const [];

    return [
      for (final entry in errors.entries)
        for (final message in entry.value) message,
    ];
  }

  FinancialReportState copyWith({
    bool? isGenerating,
    FinancialReportDocument? document,
    SavedFinancialReport? savedFile,
    String? error,
    Map<String, List<String>>? validationErrors,
    bool? isForbidden,
    bool? isOpening,
    bool? isSharing,
    String? storageError,
    bool clearDocument = false,
    bool clearSavedFile = false,
    bool clearError = false,
    bool clearValidationErrors = false,
    bool clearStorageError = false,
  }) {
    return FinancialReportState(
      isGenerating: isGenerating ?? this.isGenerating,
      document: clearDocument ? null : (document ?? this.document),
      savedFile: clearSavedFile ? null : (savedFile ?? this.savedFile),
      error: clearError ? null : (error ?? this.error),
      validationErrors: clearValidationErrors
          ? null
          : (validationErrors ?? this.validationErrors),
      isForbidden: isForbidden ?? this.isForbidden,
      isOpening: isOpening ?? this.isOpening,
      isSharing: isSharing ?? this.isSharing,
      storageError: clearStorageError
          ? null
          : (storageError ?? this.storageError),
    );
  }
}

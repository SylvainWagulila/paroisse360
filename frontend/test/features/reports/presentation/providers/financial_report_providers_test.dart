import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/reports/data/models/financial_report_model.dart';
import 'package:paroisse360/features/reports/data/repositories/financial_report_repository_impl.dart';
import 'package:paroisse360/features/reports/domain/services/report_file_service.dart';
import 'package:paroisse360/features/reports/presentation/providers/financial_report_providers.dart';

class _FakeReportRepository implements FinancialReportRepository {
  Future<FinancialReportDocument> Function(FinancialReportRequest request)?
      onGenerate;
  int generateCalls = 0;
  FinancialReportRequest? lastRequest;

  @override
  Future<FinancialReportDocument> generate(
    FinancialReportRequest request,
  ) async {
    generateCalls++;
    lastRequest = request;
    if (onGenerate != null) return onGenerate!(request);
    return _document(request);
  }
}

class _FakeReportFileService implements ReportFileService {
  Future<SavedFinancialReport> Function(FinancialReportDocument document)?
      onSave;
  Future<ReportFileActionResult> Function(SavedFinancialReport file)? onOpen;
  Future<ReportFileActionResult> Function(SavedFinancialReport file)? onShare;

  int saveCalls = 0;
  int openCalls = 0;
  int shareCalls = 0;
  SavedFinancialReport? lastOpened;
  SavedFinancialReport? lastShared;

  @override
  Future<SavedFinancialReport> save(
    FinancialReportDocument document,
  ) async {
    saveCalls++;
    if (onSave != null) return onSave!(document);
    return _saved(document);
  }

  @override
  Future<ReportFileActionResult> open(SavedFinancialReport file) async {
    openCalls++;
    lastOpened = file;
    if (onOpen != null) return onOpen!(file);
    return const ReportFileActionResult.success();
  }

  @override
  Future<ReportFileActionResult> share(SavedFinancialReport file) async {
    shareCalls++;
    lastShared = file;
    if (onShare != null) return onShare!(file);
    return const ReportFileActionResult.success();
  }
}

FinancialReportDocument _document(FinancialReportRequest request) {
  return FinancialReportDocument(
    bytes: Uint8List.fromList('%PDF-1.7\nrapport'.codeUnits),
    fileName: request.expectedFileName,
    contentType: 'application/pdf',
    request: request,
  );
}

SavedFinancialReport _saved(FinancialReportDocument document) {
  return SavedFinancialReport(
    path: '/private/reports/${document.fileName}',
    fileName: document.fileName,
    sizeBytes: document.sizeBytes,
  );
}

FinancialReportRequest _request({bool includeDetails = false}) {
  return FinancialReportRequest(
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    includeDetails: includeDetails,
  );
}

ProviderContainer _container({
  _FakeReportRepository? repository,
  _FakeReportFileService? fileService,
}) {
  final container = ProviderContainer(
    overrides: [
      financialReportRepositoryProvider.overrideWithValue(
        repository ?? _FakeReportRepository(),
      ),
      reportFileServiceProvider.overrideWithValue(
        fileService ?? _FakeReportFileService(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('génère puis enregistre automatiquement le PDF', () async {
    final repository = _FakeReportRepository();
    final fileService = _FakeReportFileService();
    final container = _container(
      repository: repository,
      fileService: fileService,
    );

    final success = await container
        .read(financialReportControllerProvider.notifier)
        .generate(_request(includeDetails: true));

    expect(success, isTrue);
    expect(repository.generateCalls, 1);
    expect(repository.lastRequest?.includeDetails, isTrue);
    expect(fileService.saveCalls, 1);

    final state = container.read(financialReportControllerProvider);
    expect(state.isGenerating, isFalse);
    expect(state.document, isNotNull);
    expect(state.savedFile, isNotNull);
    expect(state.error, isNull);
    expect(state.storageError, isNull);
  });

  test('ne génère pas une période invalide', () async {
    final repository = _FakeReportRepository();
    final container = _container(repository: repository);

    final success = await container
        .read(financialReportControllerProvider.notifier)
        .generate(
          FinancialReportRequest(
            startDate: DateTime(2026, 11, 30),
            endDate: DateTime(2026, 11, 1),
          ),
        );

    expect(success, isFalse);
    expect(repository.generateCalls, 0);
    final state = container.read(financialReportControllerProvider);
    expect(state.error, contains('postérieure ou égale'));
    expect(state.isGenerating, isFalse);
  });

  test('empêche les doubles soumissions pendant la génération', () async {
    final completer = Completer<FinancialReportDocument>();
    final repository = _FakeReportRepository()
      ..onGenerate = (_) => completer.future;
    final container = _container(repository: repository);
    final controller =
        container.read(financialReportControllerProvider.notifier);

    final first = controller.generate(_request());
    final second = await controller.generate(_request());

    expect(second, isFalse);
    expect(repository.generateCalls, 1);
    expect(
      container.read(financialReportControllerProvider).isGenerating,
      isTrue,
    );

    completer.complete(_document(_request()));
    expect(await first, isTrue);
  });

  test('expose les erreurs 422 du backend', () async {
    final repository = _FakeReportRepository()
      ..onGenerate = (_) async {
        throw const ApiException(
          message: 'Erreur de validation.',
          statusCode: 422,
          validationErrors: {
            'end_date': ['La période dépasse 366 jours.'],
          },
        );
      };
    final container = _container(repository: repository);

    final success = await container
        .read(financialReportControllerProvider.notifier)
        .generate(_request());

    expect(success, isFalse);
    final state = container.read(financialReportControllerProvider);
    expect(state.error, 'Erreur de validation.');
    expect(state.validationMessages, ['La période dépasse 366 jours.']);
    expect(state.document, isNull);
    expect(state.isForbidden, isFalse);
  });

  test('marque une réponse 403 comme interdite', () async {
    final repository = _FakeReportRepository()
      ..onGenerate = (_) async {
        throw const ApiException(
          message: 'Action non autorisée.',
          statusCode: 403,
        );
      };
    final container = _container(repository: repository);

    await container
        .read(financialReportControllerProvider.notifier)
        .generate(_request());

    final state = container.read(financialReportControllerProvider);
    expect(state.isForbidden, isTrue);
    expect(state.error, 'Action non autorisée.');
  });

  test('gère un échec réseau générique', () async {
    final repository = _FakeReportRepository()
      ..onGenerate = (_) async {
        throw const ApiException(
          message: 'Impossible de joindre le serveur.',
          code: 'NETWORK_ERROR',
        );
      };
    final container = _container(repository: repository);

    await container
        .read(financialReportControllerProvider.notifier)
        .generate(_request());

    expect(
      container.read(financialReportControllerProvider).error,
      'Impossible de joindre le serveur.',
    );
  });

  test('conserve le PDF si l’enregistrement échoue puis réessaie', () async {
    final repository = _FakeReportRepository();
    final fileService = _FakeReportFileService()
      ..onSave = (_) async => throw const FileSystemException('plein');
    final container = _container(
      repository: repository,
      fileService: fileService,
    );
    final controller =
        container.read(financialReportControllerProvider.notifier);

    final success = await controller.generate(_request());
    expect(success, isTrue);

    var state = container.read(financialReportControllerProvider);
    expect(state.document, isNotNull);
    expect(state.savedFile, isNull);
    expect(state.storageError, contains('n\'a pas pu être enregistré'));

    fileService.onSave = (document) async => _saved(document);
    expect(await controller.retrySave(), isTrue);

    state = container.read(financialReportControllerProvider);
    expect(state.savedFile, isNotNull);
    expect(state.storageError, isNull);
  });

  test('ouvre et partage le fichier réellement enregistré', () async {
    final repository = _FakeReportRepository();
    final fileService = _FakeReportFileService();
    final container = _container(
      repository: repository,
      fileService: fileService,
    );
    final controller =
        container.read(financialReportControllerProvider.notifier);

    await controller.generate(_request());

    final openResult = await controller.openDocument();
    expect(openResult?.status, ReportFileActionStatus.success);
    expect(fileService.openCalls, 1);
    expect(fileService.lastOpened?.path, endsWith('.pdf'));

    final shareResult = await controller.shareDocument();
    expect(shareResult?.status, ReportFileActionStatus.success);
    expect(fileService.shareCalls, 1);
    expect(fileService.lastShared?.fileName, endsWith('.pdf'));

    // Le PDF n'est enregistré qu'une seule fois pour les deux actions.
    expect(fileService.saveCalls, 1);
  });

  test('remonte un message quand aucune application ne peut ouvrir le PDF',
      () async {
    final repository = _FakeReportRepository();
    final fileService = _FakeReportFileService()
      ..onOpen = (_) async => const ReportFileActionResult.unavailable(
            'Aucune application compatible.',
          );
    final container = _container(
      repository: repository,
      fileService: fileService,
    );
    final controller =
        container.read(financialReportControllerProvider.notifier);

    await controller.generate(_request());
    final result = await controller.openDocument();

    expect(result?.isFailure, isTrue);
    expect(result?.message, 'Aucune application compatible.');
    expect(
      container.read(financialReportControllerProvider).isOpening,
      isFalse,
    );
  });

  test('réinitialise l’écran et les erreurs', () async {
    final container = _container();
    final controller =
        container.read(financialReportControllerProvider.notifier);

    await controller.generate(_request());
    await controller.generate(
      FinancialReportRequest(
        startDate: DateTime(2026, 11, 30),
        endDate: DateTime(2026, 11, 1),
      ),
    );
    expect(container.read(financialReportControllerProvider).error, isNotNull);

    controller.clearErrors();
    expect(container.read(financialReportControllerProvider).error, isNull);

    controller.reset();
    final state = container.read(financialReportControllerProvider);
    expect(state.document, isNull);
    expect(state.savedFile, isNull);
    expect(state.error, isNull);
  });
}

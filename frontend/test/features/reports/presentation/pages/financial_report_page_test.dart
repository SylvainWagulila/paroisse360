import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/constants/app_routes.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/reports/data/models/financial_report_model.dart';
import 'package:paroisse360/features/reports/data/repositories/financial_report_repository_impl.dart';
import 'package:paroisse360/features/reports/domain/services/report_file_service.dart';
import 'package:paroisse360/features/reports/presentation/pages/financial_report_page.dart';
import 'package:paroisse360/features/reports/presentation/providers/financial_report_providers.dart';
import 'package:paroisse360/features/reports/presentation/widgets/financial_report_widgets.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _WidgetFakeReportRepository implements FinancialReportRepository {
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

class _WidgetFakeReportFileService implements ReportFileService {
  Future<SavedFinancialReport> Function(FinancialReportDocument document)?
      onSave;
  Future<ReportFileActionResult> Function(SavedFinancialReport file)? onOpen;
  Future<ReportFileActionResult> Function(SavedFinancialReport file)? onShare;

  int saveCalls = 0;
  int openCalls = 0;
  int shareCalls = 0;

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
    if (onOpen != null) return onOpen!(file);
    return const ReportFileActionResult.success();
  }

  @override
  Future<ReportFileActionResult> share(SavedFinancialReport file) async {
    shareCalls++;
    if (onShare != null) return onShare!(file);
    return const ReportFileActionResult.success();
  }
}

FinancialReportDocument _document(FinancialReportRequest request) {
  return FinancialReportDocument(
    bytes: Uint8List.fromList('%PDF-1.7\nrapport de test'.codeUnits),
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

const _exportUser = AuthUser(
  id: 21,
  name: 'Trésorier Paroisse',
  email: 'tresorier@paroisse.cd',
  isActive: true,
  roles: ['tresorier'],
  permissions: ['reports.financial.export'],
);

const _userWithoutReportPermission = AuthUser(
  id: 22,
  name: 'Secrétaire',
  email: 'secretaire@paroisse.cd',
  isActive: true,
  roles: ['secretaire'],
  permissions: ['members.view'],
);

Widget _buildApp({
  required AuthUser user,
  _WidgetFakeReportRepository? repository,
  _WidgetFakeReportFileService? fileService,
}) {
  final router = GoRouter(
    initialLocation: AppRoutes.reports,
    routes: [
      GoRoute(
        path: AppRoutes.finances,
        builder: (_, _) => const Scaffold(body: Text('Page finances')),
      ),
      GoRoute(
        path: AppRoutes.reports,
        builder: (_, _) => const FinancialReportPage(),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(
        () => FixedAuthController(AuthState.authenticated(user)),
      ),
      financialReportRepositoryProvider.overrideWithValue(
        repository ?? _WidgetFakeReportRepository(),
      ),
      reportFileServiceProvider.overrideWithValue(
        fileService ?? _WidgetFakeReportFileService(),
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

Future<void> _tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('FinancialReportPage', () {
    testWidgets('affiche le formulaire initial et la période par défaut', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp(user: _exportUser));
      await tester.pumpAndSettle();

      expect(find.byType(FinancialReportPage), findsOneWidget);
      expect(find.text('Rapports'), findsOneWidget);
      expect(find.text('Rapports financiers PDF'), findsOneWidget);
      expect(find.text('Rapport financier de période'), findsOneWidget);
      expect(find.text('Période du rapport'), findsOneWidget);
      expect(find.text('Devise'), findsOneWidget);
      expect(find.text('Inclure le détail des opérations'), findsOneWidget);
      expect(
        find.byKey(FinancialReportPage.generateButtonKey),
        findsOneWidget,
      );
      expect(
        find.text('Générer le rapport PDF'),
        findsOneWidget,
      );
      expect(find.byKey(FinancialReportPage.forbiddenKey), findsNothing);
    });

    testWidgets('refuse l’accès sans reports.financial.export', (tester) async {
      await tester.pumpWidget(
        _buildApp(user: _userWithoutReportPermission),
      );
      await tester.pumpAndSettle();

      expect(find.text('Accès non autorisé'), findsOneWidget);
      expect(
        find.textContaining('permission de générer les rapports'),
        findsOneWidget,
      );
      expect(
        find.byKey(FinancialReportPage.generateButtonKey),
        findsNothing,
      );

      await tester.tap(find.text('Retour aux finances'));
      await tester.pumpAndSettle();
      expect(find.text('Page finances'), findsOneWidget);
    });

    testWidgets('génère le PDF puis permet de l’ouvrir et de le partager', (
      tester,
    ) async {
      final repository = _WidgetFakeReportRepository();
      final fileService = _WidgetFakeReportFileService();

      await tester.pumpWidget(
        _buildApp(
          user: _exportUser,
          repository: repository,
          fileService: fileService,
        ),
      );
      await tester.pumpAndSettle();

      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportPage.generateButtonKey),
      );

      expect(repository.generateCalls, 1);
      expect(fileService.saveCalls, 1);
      expect(find.text('Rapport généré'), findsOneWidget);
      expect(find.text('PDF enregistré sur l\'appareil.'), findsOneWidget);
      expect(
        find.text(repository.lastRequest!.expectedFileName),
        findsOneWidget,
      );
      expect(
        find.byKey(FinancialReportResultCard.openButtonKey),
        findsOneWidget,
      );
      expect(
        find.byKey(FinancialReportResultCard.shareButtonKey),
        findsOneWidget,
      );

      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportResultCard.openButtonKey),
      );
      expect(fileService.openCalls, 1);

      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportResultCard.shareButtonKey),
      );
      expect(fileService.shareCalls, 1);

      // Le document n'est enregistré qu'une seule fois pour les deux actions.
      expect(fileService.saveCalls, 1);
    });

    testWidgets('envoie la devise et l’option de détail sélectionnées', (
      tester,
    ) async {
      final repository = _WidgetFakeReportRepository();

      await tester.pumpWidget(
        _buildApp(user: _exportUser, repository: repository),
      );
      await tester.pumpAndSettle();

      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportCurrencySelector.keyFor('USD')),
      );
      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportPage.includeDetailsKey),
      );
      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportPage.generateButtonKey),
      );

      final request = repository.lastRequest;
      expect(request, isNotNull);
      expect(request!.currencyCode, 'USD');
      expect(request.includeDetails, isTrue);
      expect(request.toQueryParameters()['currency_code'], 'USD');
      expect(request.toQueryParameters()['include_details'], 'true');
      expect(find.text('Détail des opérations inclus'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
    });

    testWidgets('affiche une erreur réseau et permet de réessayer', (
      tester,
    ) async {
      final repository = _WidgetFakeReportRepository()
        ..onGenerate = (_) async {
          throw const ApiException(
            message: 'Impossible de joindre le serveur.',
            code: 'NETWORK_ERROR',
          );
        };

      await tester.pumpWidget(
        _buildApp(user: _exportUser, repository: repository),
      );
      await tester.pumpAndSettle();

      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportPage.generateButtonKey),
      );

      expect(find.text('Impossible de joindre le serveur.'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);

      repository.onGenerate = (request) async => _document(request);
      await _tapAndSettle(
        tester,
        find.byKey(const Key('report_error_retry_button')),
      );

      expect(repository.generateCalls, 2);
      expect(find.text('Rapport généré'), findsOneWidget);
    });

    testWidgets('affiche la carte d’accès refusé sur une réponse 403', (
      tester,
    ) async {
      final repository = _WidgetFakeReportRepository()
        ..onGenerate = (_) async {
          throw const ApiException(
            message: 'Action non autorisée.',
            statusCode: 403,
          );
        };

      await tester.pumpWidget(
        _buildApp(user: _exportUser, repository: repository),
      );
      await tester.pumpAndSettle();

      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportPage.generateButtonKey),
      );

      expect(
        find.byKey(FinancialReportPage.forbiddenKey),
        findsOneWidget,
      );
      expect(find.text('Accès refusé'), findsOneWidget);
      expect(
        find.textContaining('reports.financial.export'),
        findsOneWidget,
      );
      expect(
        find.byKey(FinancialReportPage.generateButtonKey),
        findsNothing,
      );
    });

    testWidgets('empêche une double soumission pendant la génération', (
      tester,
    ) async {
      final completer = Completer<FinancialReportDocument>();
      final repository = _WidgetFakeReportRepository()
        ..onGenerate = (_) => completer.future;

      await tester.pumpWidget(
        _buildApp(user: _exportUser, repository: repository),
      );
      await tester.pumpAndSettle();

      final generateButton = find.byKey(
        FinancialReportPage.generateButtonKey,
      );
      await tester.ensureVisible(generateButton);
      await tester.pumpAndSettle();

      await tester.tap(generateButton);
      await tester.pump();

      expect(
        find.descendant(
          of: generateButton,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(repository.generateCalls, 1);

      await tester.tap(generateButton, warnIfMissed: false);
      await tester.pump();
      expect(repository.generateCalls, 1);

      completer.complete(
        _document(
          FinancialReportRequest(
            startDate: DateTime.now(),
            endDate: DateTime.now(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rapport généré'), findsOneWidget);
    });

    testWidgets('conserve le PDF et propose de réessayer l’enregistrement', (
      tester,
    ) async {
      final fileService = _WidgetFakeReportFileService()
        ..onSave = (_) async => throw const FileSystemException('plein');

      await tester.pumpWidget(
        _buildApp(user: _exportUser, fileService: fileService),
      );
      await tester.pumpAndSettle();

      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportPage.generateButtonKey),
      );

      expect(find.text('Rapport généré'), findsOneWidget);
      expect(find.text('PDF généré, enregistrement en attente.'), findsOneWidget);
      expect(
        find.byKey(FinancialReportResultCard.retrySaveButtonKey),
        findsOneWidget,
      );

      fileService.onSave = (document) async => _saved(document);
      await _tapAndSettle(
        tester,
        find.byKey(FinancialReportResultCard.retrySaveButtonKey),
      );

      expect(fileService.saveCalls, 2);
      expect(find.text('PDF enregistré sur l\'appareil.'), findsOneWidget);
    });
  });
}

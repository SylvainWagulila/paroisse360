import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/reports/data/datasources/financial_report_remote_data_source.dart';
import 'package:paroisse360/features/reports/data/models/financial_report_model.dart';
import 'package:paroisse360/features/reports/data/repositories/financial_report_repository_impl.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);
}

void main() {
  final request = FinancialReportRequest(
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    currencyCode: 'usd',
    includeDetails: true,
  );

  Dio buildDio(Future<ResponseBody> Function(RequestOptions options) handler) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.httpClientAdapter = _FakeAdapter(handler);
    return dio;
  }

  test('télécharge le PDF avec les bons paramètres et en-têtes', () async {
    RequestOptions? captured;
    final pdfBytes = Uint8List.fromList(
      '%PDF-1.7\nrapport de test'.codeUnits,
    );

    final dio = buildDio((options) async {
      captured = options;
      return ResponseBody.fromBytes(
        pdfBytes,
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
          'content-disposition': [
            'attachment; filename="rapport-financier_2026-11-01_2026-11-30_USD.pdf"',
          ],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));
    final document = await repository.generate(request);

    expect(captured, isNotNull);
    expect(captured!.method, 'GET');
    expect(captured!.path, '/reports/financial/pdf');
    expect(captured!.queryParameters, {
      'start_date': '2026-11-01',
      'end_date': '2026-11-30',
      'currency_code': 'USD',
      'include_details': 'true',
    });
    expect(captured!.responseType, ResponseType.bytes);
    expect(captured!.headers['Accept'], 'application/pdf');

    expect(document.bytes, pdfBytes);
    expect(document.contentType, 'application/pdf');
    expect(
      document.fileName,
      'rapport-financier_2026-11-01_2026-11-30_USD.pdf',
    );
    expect(document.hasPdfSignature, isTrue);
  });

  test('utilise un nom de repli si Content-Disposition est absent', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromBytes(
        '%PDF-1.4\ncontenu'.codeUnits,
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));
    final document = await repository.generate(request);

    expect(
      document.fileName,
      'rapport-financier_2026-11-01_2026-11-30_USD.pdf',
    );
  });

  test('neutralise un nom de fichier fourni avec un chemin', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromBytes(
        '%PDF-1.4\ncontenu'.codeUnits,
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
          'content-disposition': [
            'attachment; filename="../../rapport.pdf"',
          ],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));
    final document = await repository.generate(request);

    expect(document.fileName, 'rapport.pdf');
  });

  test('rejette un corps vide sans le considérer comme un PDF', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromBytes(
        const <int>[],
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));

    await expectLater(
      () => repository.generate(request),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'INVALID_DOCUMENT')
            .having((e) => e.message, 'message', contains('document vide')),
      ),
    );
  });

  test('rejette un Content-Type non PDF', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromBytes(
        '%PDF-1.4\ncontenu'.codeUnits,
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));

    await expectLater(
      () => repository.generate(request),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'INVALID_DOCUMENT'),
      ),
    );
  });

  test('rejette des octets qui ne commencent pas par %PDF-', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromBytes(
        utf8.encode('{"data":"pas un pdf"}'),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));

    await expectLater(
      () => repository.generate(request),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'INVALID_DOCUMENT'),
      ),
    );
  });

  test('décode les erreurs JSON reçues en ResponseType.bytes', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'message': 'Erreur de validation.',
          'code': 'VALIDATION_ERROR',
          'errors': {
            'end_date': [
              'La date de fin doit être postérieure ou égale à la date de début.',
            ],
          },
        }),
        422,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));

    await expectLater(
      () => repository.generate(request),
      throwsA(
        isA<ApiException>()
            .having((e) => e.isValidationError, 'isValidationError', isTrue)
            .having((e) => e.message, 'message', 'Erreur de validation.')
            .having(
              (e) => e.validationErrors?['end_date']?.first,
              'end_date error',
              contains('postérieure'),
            ),
      ),
    );
  });

  test('conserve le message backend pour une permission refusée', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'message': 'Action non autorisée.',
          'code': 'FORBIDDEN',
        }),
        403,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));

    await expectLater(
      () => repository.generate(request),
      throwsA(
        isA<ApiException>()
            .having((e) => e.isForbidden, 'isForbidden', isTrue)
            .having((e) => e.message, 'message', 'Action non autorisée.'),
      ),
    );
  });

  test('conserve le message backend pour une erreur serveur', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'message': 'Erreur interne de génération.',
          'code': 'SERVER_ERROR',
        }),
        500,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final repository =
        FinancialReportRepositoryImpl(FinancialReportRemoteDataSource(dio));

    await expectLater(
      () => repository.generate(request),
      throwsA(
        isA<ApiException>()
            .having((e) => e.isServerError, 'isServerError', isTrue)
            .having((e) => e.message, 'message', contains('Erreur interne')),
      ),
    );
  });
}

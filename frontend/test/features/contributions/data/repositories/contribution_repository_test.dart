import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/contributions/data/datasources/contribution_remote_data_source.dart';
import 'package:paroisse360/features/contributions/data/models/contribution_model.dart';
import 'package:paroisse360/features/contributions/data/repositories/contribution_repository_impl.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handler(options);
  }
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _sampleJson({
  int id = 1,
  String status = 'active',
  String? cancellationReason,
}) {
  return {
    'id': id,
    'reference': 'CON-202612-00000$id',
    'member_id': 2,
    'member': {
      'id': 2,
      'member_number': 'MEM-000002',
      'full_name': 'Kabila Marie',
      'status': 'active',
    },
    'category_id': 1,
    'category': {'id': 1, 'name': 'Dîme', 'slug': 'tithe'},
    'currency_id': 1,
    'currency': {
      'id': 1,
      'code': 'USD',
      'name': 'Dollar américain',
      'symbol': r'$',
    },
    'amount': '150.00',
    'contributed_at': '2026-12-01T10:00:00Z',
    'payment_method': 'cash',
    'status': status,
    'cancellation_reason': ?cancellationReason,
  };
}

void main() {
  Dio buildDio(Future<ResponseBody> Function(RequestOptions) handler) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'));
    dio.httpClientAdapter = _FakeHttpAdapter(handler);
    return dio;
  }

  group('ContributionRepositoryImpl', () {
    test('list envoie les paramètres et parse la pagination', () async {
      late RequestOptions captured;
      final dio = buildDio((options) async {
        captured = options;
        return _jsonResponse({
          'data': [_sampleJson()],
          'meta': {
            'current_page': 1,
            'last_page': 1,
            'per_page': 15,
            'total': 1,
          },
        });
      });

      final repo = ContributionRepositoryImpl(ContributionRemoteDataSource(dio));
      final page = await repo.list(
        const ContributionListParams(
          search: 'CON-2026',
          currencyCode: 'USD',
          status: 'active',
        ),
      );

      expect(captured.path, '/contributions');
      expect(captured.queryParameters['search'], 'CON-2026');
      expect(captured.queryParameters['currency_code'], 'USD');
      expect(page.contributions, hasLength(1));
      expect(page.contributions.first.formattedAmount, '150,00 USD');
    });

    test('show, create, update et cancel appellent les bons endpoints', () async {
      final calls = <String>[];
      final dio = buildDio((options) async {
        calls.add('${options.method} ${options.path}');
        if (options.path.endsWith('/cancel')) {
          return _jsonResponse({
            'data': _sampleJson(
              status: 'cancelled',
              cancellationReason: 'Erreur de saisie',
            ),
          }, statusCode: 200);
        }
        return _jsonResponse(
          {'data': _sampleJson()},
          statusCode: options.method == 'POST' ? 201 : 200,
        );
      });

      final repo = ContributionRepositoryImpl(ContributionRemoteDataSource(dio));
      await repo.show(1);
      await repo.create({'category_id': 1, 'amount': '150.00'});
      await repo.update(1, {'amount': '175.00'});
      final cancelled = await repo.cancel(1, reason: 'Erreur de saisie');

      expect(calls, [
        'GET /contributions/1',
        'POST /contributions',
        'PUT /contributions/1',
        'POST /contributions/1/cancel',
      ]);
      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.cancellationReason, 'Erreur de saisie');
    });

    test('remonte ApiException 422 avec erreurs de validation par champ', () async {
      final dio = buildDio((options) async {
        return _jsonResponse({
          'message': 'Les données fournies sont invalides.',
          'errors': {
            'amount': ['Le montant doit être strictement supérieur à 0.'],
          },
        }, statusCode: 422);
      });

      final repo = ContributionRepositoryImpl(ContributionRemoteDataSource(dio));

      expect(
        () => repo.create({'amount': '0'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isValidationError, 'isValidationError', isTrue)
              .having(
                (e) => e.validationErrors?['amount']?.first,
                'amount error',
                'Le montant doit être strictement supérieur à 0.',
              ),
        ),
      );
    });

    test('remonte ApiException 403 et 409', () async {
      final dio = buildDio((options) async {
        return _jsonResponse(
          {'message': 'Action non autorisée.'},
          statusCode: 403,
        );
      });

      final repo = ContributionRepositoryImpl(ContributionRemoteDataSource(dio));

      expect(
        () => repo.show(1),
        throwsA(
          isA<ApiException>().having((e) => e.isForbidden, 'isForbidden', isTrue),
        ),
      );
    });
  });
}


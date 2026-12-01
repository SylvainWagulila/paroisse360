import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/expenses/data/datasources/expense_remote_data_source.dart';
import 'package:paroisse360/features/expenses/data/models/expense_model.dart';
import 'package:paroisse360/features/expenses/data/repositories/expense_repository_impl.dart';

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
  Map<String, dynamic> expenseJson({String status = 'active'}) => {
    'id': 5,
    'reference': 'EXP-202612-000005',
    'label': 'Achat fournitures',
    'category_id': 6,
    'category': {'id': 6, 'name': 'Matériel', 'slug': 'equipment'},
    'currency_id': 1,
    'currency': {
      'id': 1,
      'code': 'USD',
      'name': 'Dollar américain',
      'symbol': r'$',
    },
    'amount': '45.00',
    'spent_at': '2026-12-01T09:00:00+00:00',
    'payment_method': 'cash',
    'status': status,
  };

  Dio buildDio(Future<ResponseBody> Function(RequestOptions options) handler) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.httpClientAdapter = _FakeAdapter(handler);
    return dio;
  }

  test('list, show, create, update, cancel call expected endpoints', () async {
    final calls = <String>[];
    final dio = buildDio((options) async {
      calls.add('${options.method} ${options.path}');
      if (options.method == 'GET' && options.path == '/expenses') {
        return ResponseBody.fromString(
          '{"data":[${_jsonEncode(expenseJson())}],"meta":{"current_page":1,"last_page":1,"per_page":15,"total":1}}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      final status = options.path.endsWith('/cancel') ? 'cancelled' : 'active';
      return ResponseBody.fromString(
        '{"data":${_jsonEncode(expenseJson(status: status))}}',
        options.method == 'POST' && options.path == '/expenses' ? 201 : 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final repo = ExpenseRepositoryImpl(ExpenseRemoteDataSource(dio));

    final page = await repo.list(const ExpenseListParams());
    expect(page.expenses, hasLength(1));

    final detail = await repo.show(5);
    expect(detail.id, 5);

    final created = await repo.create({'label': 'Achat fournitures'});
    expect(created.reference, 'EXP-202612-000005');

    final updated = await repo.update(5, {'label': 'Achat papier'});
    expect(updated.id, 5);

    final cancelled = await repo.cancel(5, reason: 'Erreur de saisie');
    expect(cancelled.isCancelled, isTrue);

    expect(calls, [
      'GET /expenses',
      'GET /expenses/5',
      'POST /expenses',
      'PUT /expenses/5',
      'POST /expenses/5/cancel',
    ]);
  });

  test('maps 422 validation errors into ApiException', () async {
    final dio = buildDio((options) async {
      return ResponseBody.fromString(
        '{"message":"Erreur de validation.","errors":{"amount":["Le montant doit être strictement positif."]}}',
        422,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final repo = ExpenseRepositoryImpl(ExpenseRemoteDataSource(dio));
    await expectLater(
      () => repo.create({'amount': '0'}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.isValidationError, 'isValidationError', isTrue)
            .having(
              (e) => e.validationErrors?['amount']?.first,
              'amount error',
              'Le montant doit être strictement positif.',
            ),
      ),
    );
  });
}

String _jsonEncode(Object? value) {
  if (value == null) return 'null';
  if (value is bool || value is num) return value.toString();
  if (value is String) {
    return '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
  }
  if (value is List) return '[${value.map(_jsonEncode).join(',')}]';
  if (value is Map) {
    final entries = value.entries
        .map((e) => '${_jsonEncode(e.key.toString())}:${_jsonEncode(e.value)}')
        .join(',');
    return '{$entries}';
  }
  return '"$value"';
}


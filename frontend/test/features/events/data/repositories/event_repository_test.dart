import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/events/data/datasources/event_remote_data_source.dart';
import 'package:paroisse360/features/events/data/models/event_model.dart';
import 'package:paroisse360/features/events/data/repositories/event_repository_impl.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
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

void main() {
  final sampleEvent = {
    'id': 5,
    'title': 'Veillée de prière',
    'description': 'Soirée paroissiale',
    'type': 'worship',
    'starts_at': '2026-12-24T20:00:00+00:00',
    'ends_at': '2026-12-24T23:00:00+00:00',
    'location': 'Église centrale',
    'manager_id': 2,
    'manager': {'id': 2, 'name': 'Sœur Marie'},
    'status': 'planned',
    'collection_target': '500.00',
    'target_currency_id': 1,
    'target_currency': {
      'id': 1,
      'code': 'USD',
      'name': 'Dollar américain',
      'symbol': '\$',
    },
    'created_at': '2026-12-01T10:00:00+00:00',
    'updated_at': '2026-12-01T10:00:00+00:00',
  };

  EventRepositoryImpl makeRepo(_StubAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.httpClientAdapter = adapter;
    return EventRepositoryImpl(EventRemoteDataSource(dio));
  }

  group('EventRepositoryImpl', () {
    test('list envoie les paramètres et parse la pagination', () async {
      final adapter = _StubAdapter(
        (_) => _jsonResponse({
          'success': true,
          'data': [sampleEvent],
          'meta': {
            'current_page': 1,
            'last_page': 2,
            'per_page': 15,
            'total': 16,
          },
        }),
      );
      final repo = makeRepo(adapter);

      final page = await repo.list(
        const EventListParams(search: 'Veillée', status: EventStatus.planned),
      );

      expect(adapter.lastOptions?.path, '/events');
      expect(adapter.lastOptions?.queryParameters['search'], 'Veillée');
      expect(adapter.lastOptions?.queryParameters['status'], 'planned');
      expect(page.events.length, 1);
      expect(page.events.first.title, 'Veillée de prière');
      expect(page.hasNextPage, isTrue);
    });

    test('show, create, update et cancel consomment les bons endpoints',
        () async {
      final adapter = _StubAdapter(
        (options) => _jsonResponse({'success': true, 'data': sampleEvent}),
      );
      final repo = makeRepo(adapter);

      final shown = await repo.show(5);
      expect(adapter.lastOptions?.method, 'GET');
      expect(adapter.lastOptions?.path, '/events/5');
      expect(shown.id, 5);

      await repo.create({'title': 'Veillée de prière'});
      expect(adapter.lastOptions?.method, 'POST');
      expect(adapter.lastOptions?.path, '/events');

      await repo.update(5, {'title': 'Veillée modifiée'});
      expect(adapter.lastOptions?.method, 'PUT');
      expect(adapter.lastOptions?.path, '/events/5');

      await repo.cancel(5, reason: 'Reporté');
      expect(adapter.lastOptions?.method, 'POST');
      expect(adapter.lastOptions?.path, '/events/5/cancel');
      expect(adapter.lastOptions?.data, {'reason': 'Reporté'});
    });

    test('transforme 403 et 422 en ApiException explicite', () async {
      final forbiddenRepo = makeRepo(
        _StubAdapter(
          (_) => _jsonResponse(
            {'message': 'Permission refusée.'},
            statusCode: 403,
          ),
        ),
      );
      await expectLater(
        forbiddenRepo.show(5),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isForbidden, 'isForbidden', isTrue)
              .having((e) => e.message, 'message', 'Permission refusée.'),
        ),
      );

      final validationRepo = makeRepo(
        _StubAdapter(
          (_) => _jsonResponse(
            {
              'message': 'Données invalides.',
              'errors': {
                'title': ['Le titre est requis.'],
              },
            },
            statusCode: 422,
          ),
        ),
      );
      await expectLater(
        validationRepo.create({}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isValidationError, 'isValidationError', isTrue)
              .having(
                (e) => e.validationErrors?['title'],
                'title errors',
                ['Le titre est requis.'],
              ),
        ),
      );
    });
  });
}


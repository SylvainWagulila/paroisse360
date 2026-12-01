import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/events/data/models/event_model.dart';

void main() {
  final Map<String, dynamic> fullEventJson = {
    'id': 10,
    'title': 'Retraite spirituelle de l\'Avent',
    'description': 'Trois jours de prière et de recueillement.',
    'type': 'worship',
    'starts_at': '2026-12-15T09:00:00+00:00',
    'ends_at': '2026-12-15T17:00:00+00:00',
    'location': 'Chapelle Saint-Joseph',
    'manager_id': 3,
    'manager': {'id': 3, 'name': 'Abbé Paul'},
    'status': 'planned',
    'collection_target': '1500.50',
    'target_currency_id': 1,
    'target_currency': {
      'id': 1,
      'code': 'USD',
      'name': 'Dollar américain',
      'symbol': '\$',
    },
    'created_at': '2026-12-01T08:00:00+00:00',
    'updated_at': '2026-12-01T08:00:00+00:00',
  };

  final Map<String, dynamic> minimalCancelledJson = {
    'id': 11,
    'title': 'Concert de charité',
    'description': null,
    'type': null,
    'starts_at': '2026-12-20T15:00:00+00:00',
    'ends_at': null,
    'location': null,
    'manager_id': null,
    'manager': null,
    'status': 'cancelled',
    'collection_target': null,
    'target_currency_id': null,
    'target_currency': null,
    'created_at': '2026-12-01T08:00:00+00:00',
    'updated_at': '2026-12-02T10:00:00+00:00',
  };

  group('EventModel', () {
    test('parse un événement complet et formate l\'objectif de collecte', () {
      final event = EventModel.fromJson(fullEventJson);

      expect(event.id, 10);
      expect(event.title, 'Retraite spirituelle de l\'Avent');
      expect(event.description, 'Trois jours de prière et de recueillement.');
      expect(event.type, 'worship');
      expect(event.typeLabel, 'Culte / Célébration');
      expect(event.location, 'Chapelle Saint-Joseph');
      expect(event.managerId, 3);
      expect(event.manager?.name, 'Abbé Paul');
      expect(event.status, EventStatus.planned);
      expect(event.statusLabel, 'Planifié');
      expect(event.isPlanned, isTrue);
      expect(event.canBeModified, isTrue);
      expect(event.canBeCancelled, isTrue);
      expect(event.targetCurrency?.code, 'USD');
      expect(event.formattedCollectionTarget, '1 500,50 USD');
      expect(event.startsAtDateTime, isNotNull);
      expect(event.endsAtDateTime, isNotNull);
    });

    test('parse un événement minimal annulé', () {
      final event = EventModel.fromJson(minimalCancelledJson);

      expect(event.id, 11);
      expect(event.description, isNull);
      expect(event.type, isNull);
      expect(event.typeLabel, 'Non précisé');
      expect(event.endsAt, isNull);
      expect(event.manager, isNull);
      expect(event.targetCurrency, isNull);
      expect(event.formattedCollectionTarget, isNull);
      expect(event.isCancelled, isTrue);
      expect(event.canBeModified, isFalse);
      expect(event.canBeCancelled, isFalse);
      expect(event.statusLabel, 'Annulé');
    });

    test('formate un montant CDF entier sans décimales superflues', () {
      final cdfEvent = EventModel.fromJson({
        ...fullEventJson,
        'collection_target': '245000.00',
        'target_currency': {
          'id': 2,
          'code': 'CDF',
          'name': 'Franc congolais',
          'symbol': 'FC',
        },
      });

      expect(cdfEvent.formattedCollectionTarget, '245 000 CDF');
    });

    test('lève FormatException si un champ obligatoire manque', () {
      expect(
        () => EventModel.fromJson({'id': 1, 'title': 'Sans date'}),
        throwsFormatException,
      );
    });
  });

  group('EventPage', () {
    test('parse les métadonnées de pagination et calcule hasNextPage', () {
      final page = EventPage.fromJson({
        'data': [fullEventJson, minimalCancelledJson],
        'meta': {
          'current_page': 1,
          'last_page': 3,
          'per_page': 15,
          'total': 32,
        },
      });

      expect(page.events.length, 2);
      expect(page.currentPage, 1);
      expect(page.lastPage, 3);
      expect(page.total, 32);
      expect(page.hasNextPage, isTrue);
    });
  });

  group('EventListParams', () {
    test('construit les query parameters et gère resetPage / atPage', () {
      const params = EventListParams(
        search: 'Avent',
        status: EventStatus.planned,
        type: 'worship',
        startDate: '2026-12-01',
        endDate: '2026-12-31',
        page: 3,
      );

      expect(params.hasActiveFilters, isTrue);
      expect(params.toQueryParameters(), {
        'search': 'Avent',
        'status': 'planned',
        'type': 'worship',
        'start_date': '2026-12-01',
        'end_date': '2026-12-31',
        'sort_by': 'starts_at',
        'sort_order': 'desc',
        'page': 3,
        'per_page': 15,
      });

      expect(params.resetPage().page, 1);
      expect(params.atPage(5).page, 5);
    });
  });
}


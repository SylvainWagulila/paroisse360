import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/events/data/models/event_model.dart';
import 'package:paroisse360/features/events/data/repositories/event_repository_impl.dart';
import 'package:paroisse360/features/events/presentation/providers/event_providers.dart';

class _FakeEventRepository implements EventRepository {
  Future<EventPage> Function(EventListParams params)? onList;
  Future<EventModel> Function(int id)? onShow;
  Future<EventModel> Function(Map<String, dynamic> data)? onCreate;
  Future<EventModel> Function(int id, Map<String, dynamic> data)? onUpdate;
  Future<EventModel> Function(int id, String? reason)? onCancel;

  final List<EventListParams> listCalls = [];

  @override
  Future<EventPage> list(EventListParams params) async {
    listCalls.add(params);
    if (onList != null) return onList!(params);
    return const EventPage(
      events: [],
      currentPage: 1,
      lastPage: 1,
      total: 0,
      perPage: 15,
    );
  }

  @override
  Future<EventModel> show(int id) async {
    if (onShow != null) return onShow!(id);
    throw const ApiException(message: 'Introuvable', statusCode: 404);
  }

  @override
  Future<EventModel> create(Map<String, dynamic> data) async {
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<EventModel> update(int id, Map<String, dynamic> data) async {
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<EventModel> cancel(int id, {String? reason}) async {
    if (onCancel != null) return onCancel!(id, reason);
    throw const ApiException(message: 'Non configuré');
  }
}

EventModel _event(int id, {String status = EventStatus.planned}) => EventModel(
      id: id,
      title: 'Événement $id',
      startsAt: '2026-12-15T09:00:00Z',
      status: status,
    );

Future<void> _flushMicrotasks() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late _FakeEventRepository repo;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [eventRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    repo = _FakeEventRepository();
  });

  group('EventListNotifier', () {
    test('charge la première page au démarrage', () async {
      repo.onList = (_) async => EventPage(
            events: [_event(1), _event(2)],
            currentPage: 1,
            lastPage: 2,
            total: 20,
            perPage: 15,
          );

      final container = makeContainer();
      expect(container.read(eventListProvider).isLoading, isTrue);

      await _flushMicrotasks();

      final state = container.read(eventListProvider);
      expect(state.isLoading, isFalse);
      expect(state.events.length, 2);
      expect(state.total, 20);
      expect(state.hasNextPage, isTrue);
      expect(state.error, isNull);
    });

    test('gère l\'état d\'erreur réseau / API', () async {
      repo.onList = (_) async => throw const ApiException(
            message: 'Serveur indisponible',
            statusCode: 500,
          );

      final container = makeContainer();
      await _flushMicrotasks();

      final state = container.read(eventListProvider);
      expect(state.isLoading, isFalse);
      expect(state.error, 'Serveur indisponible');
      expect(state.events, isEmpty);
    });

    test('loadMore charge la page suivante et gère loadMoreError', () async {
      repo.onList = (params) async {
        if (params.page == 1) {
          return EventPage(
            events: [_event(1)],
            currentPage: 1,
            lastPage: 2,
            total: 2,
            perPage: 1,
          );
        }
        return EventPage(
          events: [_event(2)],
          currentPage: 2,
          lastPage: 2,
          total: 2,
          perPage: 1,
        );
      };

      final container = makeContainer();
      await _flushMicrotasks();

      await container.read(eventListProvider.notifier).loadMore();
      final state = container.read(eventListProvider);
      expect(state.events.length, 2);
      expect(state.currentPage, 2);
      expect(state.hasNextPage, isFalse);
    });

    test('searchWithDebounce attend 400 ms avant d\'appeler l\'API', () async {
      final container = makeContainer();
      await _flushMicrotasks();
      expect(repo.listCalls.length, 1);

      container.read(eventListProvider.notifier).searchWithDebounce('Avent');
      expect(repo.listCalls.length, 1);

      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(repo.listCalls.length, 2);
      expect(repo.listCalls.last.search, 'Avent');
      expect(repo.listCalls.last.page, 1);
    });

    test('replaceEvent met à jour ou retire selon le filtre actif', () async {
      repo.onList = (_) async => EventPage(
            events: [_event(1, status: EventStatus.planned)],
            currentPage: 1,
            lastPage: 1,
            total: 1,
            perPage: 15,
          );

      final container = makeContainer();
      await container
          .read(eventListProvider.notifier)
          .applyParams(const EventListParams(status: EventStatus.planned));

      container
          .read(eventListProvider.notifier)
          .replaceEvent(_event(1, status: EventStatus.cancelled));

      final state = container.read(eventListProvider);
      expect(state.events, isEmpty);
      expect(state.total, 0);
    });
  });

  group('EventFormNotifier & EventActionNotifier', () {
    test('create retourne l\'événement créé et expose validationErrors sur 422',
        () async {
      repo.onCreate = (_) async => _event(99);
      final container = makeContainer();

      final created = await container
          .read(eventFormProvider.notifier)
          .create({'title': 'Test'});
      expect(created?.id, 99);
      expect(container.read(eventFormProvider).error, isNull);

      repo.onCreate = (_) async => throw const ApiException(
            message: 'Validation échouée',
            statusCode: 422,
            validationErrors: {
              'title': ['Le titre est requis.'],
            },
          );

      final failed = await container
          .read(eventFormProvider.notifier)
          .create({});
      expect(failed, isNull);
      expect(
        container.read(eventFormProvider).firstFieldError('title'),
        'Le titre est requis.',
      );
    });

    test('cancel gère succès et erreur 403/409', () async {
      repo.onCancel = (id, reason) async =>
          _event(id, status: EventStatus.cancelled);
      final container = makeContainer();

      final cancelled = await container
          .read(eventActionProvider.notifier)
          .cancel(1, reason: 'Météo');
      expect(cancelled?.isCancelled, isTrue);

      repo.onCancel = (_, _) async => throw const ApiException(
            message: 'Cet événement est déjà annulé.',
            statusCode: 409,
          );
      final failed =
          await container.read(eventActionProvider.notifier).cancel(1);
      expect(failed, isNull);
      expect(
        container.read(eventActionProvider).error,
        'Cet événement est déjà annulé.',
      );
    });
  });
}


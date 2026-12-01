import '../datasources/event_remote_data_source.dart';
import '../models/event_model.dart';

/// Repository du module Événements.
///
/// Interface permettant de substituer la source de données réelle par un mock
/// dans les tests unitaires et widgets.
abstract interface class EventRepository {
  Future<EventPage> list(EventListParams params);
  Future<EventModel> show(int id);
  Future<EventModel> create(Map<String, dynamic> data);
  Future<EventModel> update(int id, Map<String, dynamic> data);
  Future<EventModel> cancel(int id, {String? reason});
}

/// Implémentation concrète utilisant [EventRemoteDataSource].
class EventRepositoryImpl implements EventRepository {
  EventRepositoryImpl(this._dataSource);

  final EventRemoteDataSource _dataSource;

  @override
  Future<EventPage> list(EventListParams params) => _dataSource.list(params);

  @override
  Future<EventModel> show(int id) => _dataSource.show(id);

  @override
  Future<EventModel> create(Map<String, dynamic> data) =>
      _dataSource.create(data);

  @override
  Future<EventModel> update(int id, Map<String, dynamic> data) =>
      _dataSource.update(id, data);

  @override
  Future<EventModel> cancel(int id, {String? reason}) =>
      _dataSource.cancel(id, reason: reason);
}


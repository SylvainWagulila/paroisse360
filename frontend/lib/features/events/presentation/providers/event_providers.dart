import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/datasources/event_remote_data_source.dart';
import '../../data/models/event_model.dart';
import '../../data/repositories/event_repository_impl.dart';
import '../state/event_state.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

final eventRemoteDataSourceProvider = Provider<EventRemoteDataSource>((ref) {
  return EventRemoteDataSource(ref.watch(dioProvider));
});

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepositoryImpl(ref.watch(eventRemoteDataSourceProvider));
});

// ─── Liste paginée ───────────────────────────────────────────────────────────

/// Notifier gérant la liste paginée des événements, la recherche, les filtres
/// et le chargement de pages supplémentaires.
class EventListNotifier extends Notifier<EventListState> {
  Timer? _debounce;
  bool _disposed = false;

  @override
  EventListState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
    });
    Future.microtask(load);
    return const EventListState.initial();
  }

  /// Charge ou recharge la première page avec les paramètres courants.
  Future<void> load() async {
    if (_disposed) return;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      events: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );

    await _fetch(state.params.resetPage());
  }

  /// Recharge avec les mêmes paramètres (pull-to-refresh).
  Future<void> refresh() => load();

  /// Change les paramètres et recharge depuis la page 1.
  Future<void> applyParams(EventListParams params) async {
    if (_disposed) return;
    _debounce?.cancel();
    final resetParams = params.resetPage();
    state = state.copyWith(
      params: resetParams,
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      events: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );
    await _fetch(resetParams);
  }

  /// Modifie uniquement la recherche avec debounce (400 ms).
  void searchWithDebounce(String query) {
    if (_disposed) return;
    _debounce?.cancel();
    final trimmed = query.trim();
    final newParams = state.params.copyWith(
      search: trimmed.isEmpty ? null : trimmed,
      clearSearch: trimmed.isEmpty,
      page: 1,
    );
    state = state.copyWith(
      params: newParams,
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      events: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetch(newParams);
    });
  }

  /// Charge la page suivante si disponible.
  Future<void> loadMore() async {
    if (_disposed ||
        !state.hasNextPage ||
        state.isLoadingMore ||
        state.isLoading) {
      return;
    }

    final nextPage = state.currentPage + 1;
    final nextParams = state.params.atPage(nextPage);

    state = state.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
    );

    try {
      final page = await ref.read(eventRepositoryProvider).list(nextParams);
      if (_disposed) return;

      state = state.copyWith(
        events: [...state.events, ...page.events],
        isLoadingMore: false,
        hasNextPage: page.hasNextPage,
        currentPage: page.currentPage,
        total: page.total,
        params: nextParams,
      );
    } on ApiException catch (e) {
      if (_disposed) return;
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: e.message,
      );
    } on Exception {
      if (_disposed) return;
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: 'Impossible de charger la suite. Réessayez.',
      );
    }
  }

  /// Met à jour un événement dans la liste locale après modification/annulation.
  void replaceEvent(EventModel updated) {
    if (_disposed) return;
    final idx = state.events.indexWhere((e) => e.id == updated.id);
    if (idx < 0) return;

    final newList = [...state.events];
    var total = state.total;

    if (state.params.status != null && updated.status != state.params.status) {
      newList.removeAt(idx);
      if (total > 0) total--;
    } else {
      newList[idx] = updated;
    }

    state = state.copyWith(events: newList, total: total);
  }

  Future<void> _fetch(EventListParams params) async {
    if (_disposed) return;
    try {
      final page = await ref.read(eventRepositoryProvider).list(params);
      if (_disposed) return;
      state = state.copyWith(
        events: page.events,
        isLoading: false,
        hasNextPage: page.hasNextPage,
        currentPage: page.currentPage,
        total: page.total,
        params: params,
        clearError: true,
      );
    } on ApiException catch (e) {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: e.message,
        events: const [],
      );
    } on Exception {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les événements. Réessayez.',
        events: const [],
      );
    }
  }
}

final eventListProvider = NotifierProvider<EventListNotifier, EventListState>(
  EventListNotifier.new,
);

// ─── Détail d'un événement ───────────────────────────────────────────────────

class EventDetailNotifier extends Notifier<AsyncValue<EventModel>> {
  EventDetailNotifier(this.eventId);

  final int eventId;
  bool _disposed = false;

  @override
  AsyncValue<EventModel> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    Future.microtask(() => _load(eventId));
    return const AsyncValue.loading();
  }

  Future<void> _load(int id) async {
    if (_disposed) return;
    state = const AsyncValue.loading();
    try {
      final event = await ref.read(eventRepositoryProvider).show(id);
      if (_disposed) return;
      state = AsyncValue.data(event);
    } on ApiException catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    } on Exception catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> refresh() => _load(eventId);

  /// Met à jour les données locales du détail sans recharger le réseau.
  void update(EventModel event) {
    if (_disposed) return;
    state = AsyncValue.data(event);
  }
}

final eventDetailProvider =
    NotifierProvider.family<EventDetailNotifier, AsyncValue<EventModel>, int>(
  EventDetailNotifier.new,
);

// ─── Action d'annulation ─────────────────────────────────────────────────────

class EventActionNotifier extends Notifier<EventActionState> {
  @override
  EventActionState build() => const EventActionState.idle();

  void reset() => state = const EventActionState.idle();

  Future<EventModel?> cancel(int id, {String? reason}) async {
    if (state.isLoading) return null;
    state = const EventActionState(isLoading: true);
    try {
      final updated = await ref
          .read(eventRepositoryProvider)
          .cancel(id, reason: reason);
      state = const EventActionState(
        isLoading: false,
        successMessage: 'Événement annulé avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      state = EventActionState(
        isLoading: false,
        error: e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const EventActionState(
        isLoading: false,
        error: 'Annulation impossible. Réessayez.',
      );
      return null;
    }
  }
}

final eventActionProvider =
    NotifierProvider<EventActionNotifier, EventActionState>(
  EventActionNotifier.new,
);

// ─── Formulaire de création / modification ───────────────────────────────────

class EventFormNotifier extends Notifier<EventActionState> {
  @override
  EventActionState build() => const EventActionState.idle();

  void clearErrors() {
    state = state.copyWith(clearError: true, clearValidation: true);
  }

  Future<EventModel?> create(Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const EventActionState(isLoading: true);
    try {
      final event = await ref.read(eventRepositoryProvider).create(data);
      state = const EventActionState(
        isLoading: false,
        successMessage: 'Événement créé avec succès.',
      );
      return event;
    } on ApiException catch (e) {
      final hasFieldErrors =
          e.validationErrors != null && e.validationErrors!.isNotEmpty;
      state = EventActionState(
        isLoading: false,
        error: (e.isValidationError && hasFieldErrors) ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const EventActionState(
        isLoading: false,
        error: 'Création impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<EventModel?> update(int id, Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const EventActionState(isLoading: true);
    try {
      final event = await ref.read(eventRepositoryProvider).update(id, data);
      state = const EventActionState(
        isLoading: false,
        successMessage: 'Événement mis à jour avec succès.',
      );
      return event;
    } on ApiException catch (e) {
      final hasFieldErrors =
          e.validationErrors != null && e.validationErrors!.isNotEmpty;
      state = EventActionState(
        isLoading: false,
        error: (e.isValidationError && hasFieldErrors) ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const EventActionState(
        isLoading: false,
        error: 'Mise à jour impossible. Réessayez.',
      );
      return null;
    }
  }
}

final eventFormProvider =
    NotifierProvider<EventFormNotifier, EventActionState>(
  EventFormNotifier.new,
);


import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/datasources/contribution_remote_data_source.dart';
import '../../data/models/contribution_model.dart';
import '../../data/repositories/contribution_repository_impl.dart';
import '../state/contribution_state.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

final contributionRemoteDataSourceProvider =
    Provider<ContributionRemoteDataSource>((ref) {
  return ContributionRemoteDataSource(ref.watch(dioProvider));
});

final contributionRepositoryProvider = Provider<ContributionRepository>((ref) {
  return ContributionRepositoryImpl(
    ref.watch(contributionRemoteDataSourceProvider),
  );
});

// ─── Liste paginée ───────────────────────────────────────────────────────────

/// Notifier gérant la liste paginée des contributions, la recherche,
/// les filtres et le chargement de pages supplémentaires.
class ContributionListNotifier extends Notifier<ContributionListState> {
  Timer? _debounce;
  bool _disposed = false;

  @override
  ContributionListState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
    });
    Future.microtask(load);
    return const ContributionListState.initial();
  }

  /// Charge ou recharge la première page avec les paramètres courants.
  Future<void> load() async {
    if (_disposed) return;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      contributions: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );

    await _fetch(state.params.resetPage());
  }

  /// Recharge avec les mêmes paramètres (pull-to-refresh).
  Future<void> refresh() => load();

  /// Change les paramètres et recharge depuis la page 1.
  Future<void> applyParams(ContributionListParams params) async {
    if (_disposed) return;
    _debounce?.cancel();
    final resetParams = params.resetPage();
    state = state.copyWith(
      params: resetParams,
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      contributions: const [],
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
      contributions: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetch(newParams);
    });
  }

  /// Charge la page suivante si disponible, sans doublonner les appels.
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
      final page =
          await ref.read(contributionRepositoryProvider).list(nextParams);
      if (_disposed) return;

      state = state.copyWith(
        contributions: [...state.contributions, ...page.contributions],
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

  /// Met à jour une contribution dans la liste locale après modification/annulation.
  void replaceContribution(ContributionModel updated) {
    if (_disposed) return;
    final idx = state.contributions.indexWhere((c) => c.id == updated.id);
    if (idx < 0) return;

    final newList = [...state.contributions];
    var total = state.total;

    if (state.params.status != null && updated.status != state.params.status) {
      newList.removeAt(idx);
      if (total > 0) total--;
    } else {
      newList[idx] = updated;
    }

    state = state.copyWith(contributions: newList, total: total);
  }

  Future<void> _fetch(ContributionListParams params) async {
    if (_disposed) return;
    try {
      final page = await ref.read(contributionRepositoryProvider).list(params);
      if (_disposed) return;
      state = state.copyWith(
        contributions: page.contributions,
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
        contributions: const [],
      );
    } on Exception {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les contributions. Réessayez.',
        contributions: const [],
      );
    }
  }
}

final contributionListProvider =
    NotifierProvider<ContributionListNotifier, ContributionListState>(
  ContributionListNotifier.new,
);

// ─── Détail d'une contribution ───────────────────────────────────────────────

class ContributionDetailNotifier
    extends Notifier<AsyncValue<ContributionModel>> {
  ContributionDetailNotifier(this.contributionId);

  final int contributionId;
  bool _disposed = false;

  @override
  AsyncValue<ContributionModel> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    Future.microtask(() => _load(contributionId));
    return const AsyncValue.loading();
  }

  Future<void> _load(int id) async {
    if (_disposed) return;
    state = const AsyncValue.loading();
    try {
      final contribution =
          await ref.read(contributionRepositoryProvider).show(id);
      if (_disposed) return;
      state = AsyncValue.data(contribution);
    } on ApiException catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    } on Exception catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> refresh() => _load(contributionId);

  /// Met à jour les données locales du détail sans recharger le réseau.
  void update(ContributionModel contribution) {
    if (_disposed) return;
    state = AsyncValue.data(contribution);
  }
}

final contributionDetailProvider = NotifierProvider.family<
    ContributionDetailNotifier, AsyncValue<ContributionModel>, int>(
  ContributionDetailNotifier.new,
);

// ─── Action d'annulation ─────────────────────────────────────────────────────

class ContributionActionNotifier extends Notifier<ContributionActionState> {
  @override
  ContributionActionState build() => const ContributionActionState.idle();

  void reset() => state = const ContributionActionState.idle();

  Future<ContributionModel?> cancel(int id, {required String reason}) async {
    if (state.isLoading) return null;
    state = const ContributionActionState(isLoading: true);
    try {
      final updated = await ref
          .read(contributionRepositoryProvider)
          .cancel(id, reason: reason);
      state = const ContributionActionState(
        isLoading: false,
        successMessage: 'Contribution annulée avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      state = ContributionActionState(
        isLoading: false,
        error: e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const ContributionActionState(
        isLoading: false,
        error: 'Annulation impossible. Réessayez.',
      );
      return null;
    }
  }
}

final contributionActionProvider =
    NotifierProvider<ContributionActionNotifier, ContributionActionState>(
  ContributionActionNotifier.new,
);

// ─── Formulaire de création / modification ───────────────────────────────────

class ContributionFormNotifier extends Notifier<ContributionActionState> {
  @override
  ContributionActionState build() => const ContributionActionState.idle();

  void clearErrors() {
    state = state.copyWith(clearError: true, clearValidation: true);
  }

  Future<ContributionModel?> create(Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const ContributionActionState(isLoading: true);
    try {
      final contribution =
          await ref.read(contributionRepositoryProvider).create(data);
      state = const ContributionActionState(
        isLoading: false,
        successMessage: 'Contribution enregistrée avec succès.',
      );
      return contribution;
    } on ApiException catch (e) {
      final hasFieldErrors =
          e.validationErrors != null && e.validationErrors!.isNotEmpty;
      state = ContributionActionState(
        isLoading: false,
        error: (e.isValidationError && hasFieldErrors) ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const ContributionActionState(
        isLoading: false,
        error: 'Enregistrement impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<ContributionModel?> update(int id, Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const ContributionActionState(isLoading: true);
    try {
      final contribution =
          await ref.read(contributionRepositoryProvider).update(id, data);
      state = const ContributionActionState(
        isLoading: false,
        successMessage: 'Contribution mise à jour avec succès.',
      );
      return contribution;
    } on ApiException catch (e) {
      final hasFieldErrors =
          e.validationErrors != null && e.validationErrors!.isNotEmpty;
      state = ContributionActionState(
        isLoading: false,
        error: (e.isValidationError && hasFieldErrors) ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const ContributionActionState(
        isLoading: false,
        error: 'Mise à jour impossible. Réessayez.',
      );
      return null;
    }
  }
}

final contributionFormProvider =
    NotifierProvider<ContributionFormNotifier, ContributionActionState>(
  ContributionFormNotifier.new,
);


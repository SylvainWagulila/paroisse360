import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/datasources/expense_remote_data_source.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../state/expense_state.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

final expenseRemoteDataSourceProvider = Provider<ExpenseRemoteDataSource>((
  ref,
) {
  return ExpenseRemoteDataSource(ref.watch(dioProvider));
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepositoryImpl(ref.watch(expenseRemoteDataSourceProvider));
});

// ─── Liste paginée ───────────────────────────────────────────────────────────

/// Notifier gérant la liste paginée des dépenses, la recherche,
/// les filtres et le chargement de pages supplémentaires.
class ExpenseListNotifier extends Notifier<ExpenseListState> {
  Timer? _debounce;
  bool _disposed = false;

  @override
  ExpenseListState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
    });
    Future.microtask(load);
    return const ExpenseListState.initial();
  }

  /// Charge ou recharge la première page avec les paramètres courants.
  Future<void> load() async {
    if (_disposed) return;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      expenses: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );

    await _fetch(state.params.resetPage());
  }

  /// Recharge avec les mêmes paramètres (pull-to-refresh).
  Future<void> refresh() => load();

  /// Change les paramètres et recharge depuis la page 1.
  Future<void> applyParams(ExpenseListParams params) async {
    if (_disposed) return;
    _debounce?.cancel();
    final resetParams = params.resetPage();
    state = state.copyWith(
      params: resetParams,
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      expenses: const [],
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
      expenses: const [],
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
      final page = await ref.read(expenseRepositoryProvider).list(nextParams);
      if (_disposed) return;

      state = state.copyWith(
        expenses: [...state.expenses, ...page.expenses],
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

  /// Met à jour une dépense dans la liste locale après modification/annulation.
  void replaceExpense(ExpenseModel updated) {
    if (_disposed) return;
    final idx = state.expenses.indexWhere((e) => e.id == updated.id);
    if (idx < 0) return;

    final newList = [...state.expenses];
    var total = state.total;

    if (state.params.status != null && updated.status != state.params.status) {
      newList.removeAt(idx);
      if (total > 0) total--;
    } else {
      newList[idx] = updated;
    }

    state = state.copyWith(expenses: newList, total: total);
  }

  Future<void> _fetch(ExpenseListParams params) async {
    if (_disposed) return;
    try {
      final page = await ref.read(expenseRepositoryProvider).list(params);
      if (_disposed) return;
      state = state.copyWith(
        expenses: page.expenses,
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
        expenses: const [],
      );
    } on Exception {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les dépenses. Réessayez.',
        expenses: const [],
      );
    }
  }
}

final expenseListProvider =
    NotifierProvider<ExpenseListNotifier, ExpenseListState>(
  ExpenseListNotifier.new,
);

// ─── Référentiels dynamiques issus des réponses API + seeders ────────────────

/// Catégories de dépenses disponibles (seedées en base + extraites des réponses API).
final availableExpenseCategoriesProvider = Provider<List<ExpenseCategory>>((
  ref,
) {
  final expenses = ref.watch(
    expenseListProvider.select((s) => s.expenses),
  );
  final byId = <int, ExpenseCategory>{
    for (final cat in ExpenseCategory.seededDefaults) cat.id: cat,
  };
  for (final expense in expenses) {
    final cat = expense.category;
    if (cat != null) {
      byId[cat.id] = cat;
    }
  }
  final list = byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
  return list;
});

/// Devises disponibles (seedées en base + extraites des réponses API).
final availableExpenseCurrenciesProvider = Provider<List<ExpenseCurrency>>((
  ref,
) {
  final expenses = ref.watch(
    expenseListProvider.select((s) => s.expenses),
  );
  final byCode = <String, ExpenseCurrency>{
    for (final cur in ExpenseCurrency.seededDefaults) cur.code: cur,
  };
  for (final expense in expenses) {
    final cur = expense.currency;
    if (cur != null) {
      byCode[cur.code] = cur;
    }
  }
  final list = byCode.values.toList()..sort((a, b) => a.id.compareTo(b.id));
  return list;
});

// ─── Détail d'une dépense ────────────────────────────────────────────────────

class ExpenseDetailNotifier extends Notifier<AsyncValue<ExpenseModel>> {
  ExpenseDetailNotifier(this.expenseId);

  final int expenseId;
  bool _disposed = false;

  @override
  AsyncValue<ExpenseModel> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    Future.microtask(() => _load(expenseId));
    return const AsyncValue.loading();
  }

  Future<void> _load(int id) async {
    if (_disposed) return;
    state = const AsyncValue.loading();
    try {
      final expense = await ref.read(expenseRepositoryProvider).show(id);
      if (_disposed) return;
      state = AsyncValue.data(expense);
    } on ApiException catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    } on Exception catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> refresh() => _load(expenseId);

  /// Met à jour les données locales du détail sans recharger le réseau.
  void update(ExpenseModel expense) {
    if (_disposed) return;
    state = AsyncValue.data(expense);
  }
}

final expenseDetailProvider = NotifierProvider.family<
    ExpenseDetailNotifier, AsyncValue<ExpenseModel>, int>(
  ExpenseDetailNotifier.new,
);

// ─── Action d'annulation ─────────────────────────────────────────────────────

class ExpenseActionNotifier extends Notifier<ExpenseActionState> {
  @override
  ExpenseActionState build() => const ExpenseActionState.idle();

  void reset() => state = const ExpenseActionState.idle();

  Future<ExpenseModel?> cancel(int id, {required String reason}) async {
    if (state.isLoading) return null;
    state = const ExpenseActionState(isLoading: true);
    try {
      final updated =
          await ref.read(expenseRepositoryProvider).cancel(id, reason: reason);
      state = const ExpenseActionState(
        isLoading: false,
        successMessage: 'Dépense annulée avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      state = ExpenseActionState(
        isLoading: false,
        error: e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const ExpenseActionState(
        isLoading: false,
        error: 'Annulation impossible. Réessayez.',
      );
      return null;
    }
  }
}

final expenseActionProvider =
    NotifierProvider<ExpenseActionNotifier, ExpenseActionState>(
  ExpenseActionNotifier.new,
);

// ─── Formulaire de création / modification ───────────────────────────────────

class ExpenseFormNotifier extends Notifier<ExpenseActionState> {
  @override
  ExpenseActionState build() => const ExpenseActionState.idle();

  void clearErrors() {
    state = state.copyWith(clearError: true, clearValidation: true);
  }

  Future<ExpenseModel?> create(Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const ExpenseActionState(isLoading: true);
    try {
      final expense = await ref.read(expenseRepositoryProvider).create(data);
      state = const ExpenseActionState(
        isLoading: false,
        successMessage: 'Dépense enregistrée avec succès.',
      );
      return expense;
    } on ApiException catch (e) {
      final hasFieldErrors =
          e.validationErrors != null && e.validationErrors!.isNotEmpty;
      state = ExpenseActionState(
        isLoading: false,
        error: (e.isValidationError && hasFieldErrors) ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const ExpenseActionState(
        isLoading: false,
        error: 'Enregistrement impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<ExpenseModel?> update(int id, Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const ExpenseActionState(isLoading: true);
    try {
      final expense =
          await ref.read(expenseRepositoryProvider).update(id, data);
      state = const ExpenseActionState(
        isLoading: false,
        successMessage: 'Dépense mise à jour avec succès.',
      );
      return expense;
    } on ApiException catch (e) {
      final hasFieldErrors =
          e.validationErrors != null && e.validationErrors!.isNotEmpty;
      state = ExpenseActionState(
        isLoading: false,
        error: (e.isValidationError && hasFieldErrors) ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const ExpenseActionState(
        isLoading: false,
        error: 'Mise à jour impossible. Réessayez.',
      );
      return null;
    }
  }
}

final expenseFormProvider =
    NotifierProvider<ExpenseFormNotifier, ExpenseActionState>(
  ExpenseFormNotifier.new,
);


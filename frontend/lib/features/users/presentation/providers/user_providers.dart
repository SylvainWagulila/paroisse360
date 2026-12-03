import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/datasources/user_remote_data_source.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/user_repository_impl.dart';
import '../state/user_state.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

/// Source de données distante, réutilisable par les providers enfants.
final userRemoteDataSourceProvider = Provider<UserRemoteDataSource>((ref) {
  return UserRemoteDataSource(ref.watch(dioProvider));
});

/// Repository Utilisateurs (injectable par les tests via override).
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(ref.watch(userRemoteDataSourceProvider));
});

// ─── Catalogue des rôles ─────────────────────────────────────────────────────

/// Catalogue `GET /users/roles` avec l'indicateur `assignable`.
///
/// Chargé uniquement lorsque l'écran a besoin de connaître les rôles
/// attribuables (permission `users.manage_roles`).
final userRoleCatalogProvider = FutureProvider.autoDispose<List<UserRoleOption>>(
  (ref) async {
    return ref.watch(userRepositoryProvider).roles();
  },
);

// ─── Liste paginée ───────────────────────────────────────────────────────────

/// Notifier gérant la liste paginée, la recherche, les filtres et la pagination.
class UserListNotifier extends Notifier<UserListState> {
  Timer? _debounce;
  bool _disposed = false;

  @override
  UserListState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
    });
    // Chargement initial automatique.
    Future.microtask(load);
    return const UserListState.initial();
  }

  /// Charge ou recharge la première page avec les paramètres courants.
  Future<void> load() async {
    if (_disposed) return;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      users: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );

    await _fetch(state.params.resetPage());
  }

  /// Recharge avec les mêmes paramètres (pull-to-refresh).
  Future<void> refresh() => load();

  /// Change les paramètres et recharge depuis la page 1.
  Future<void> applyParams(UserListParams params) async {
    if (_disposed) return;
    _debounce?.cancel();
    state = state.copyWith(
      params: params.resetPage(),
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      users: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );
    await _fetch(params.resetPage());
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
      users: const [],
      hasNextPage: false,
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
      final page = await ref.read(userRepositoryProvider).list(nextParams);
      if (_disposed) return;

      state = state.copyWith(
        users: [...state.users, ...page.users],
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

  /// Remplace un utilisateur dans la liste locale après une mutation.
  ///
  /// Si le compte ne correspond plus aux filtres actifs, il est retiré de la
  /// liste afin d'éviter d'afficher un résultat incohérent.
  void replaceUser(UserModel updated) {
    if (_disposed) return;
    final idx = state.users.indexWhere((user) => user.id == updated.id);
    if (idx < 0) return;

    final params = state.params;
    final matchesRole = params.role == null || updated.roles.contains(params.role);
    final matchesStatus =
        params.isActive == null || updated.isActive == params.isActive;

    final newList = [...state.users];
    var total = state.total;

    if (!matchesRole || !matchesStatus) {
      newList.removeAt(idx);
      if (total > 0) total--;
    } else {
      newList[idx] = updated;
    }

    state = state.copyWith(users: newList, total: total);
  }

  Future<void> _fetch(UserListParams params) async {
    if (_disposed) return;
    try {
      final page = await ref.read(userRepositoryProvider).list(params);
      if (_disposed) return;
      state = state.copyWith(
        users: page.users,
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
        users: const [],
      );
    } on Exception {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les utilisateurs. Réessayez.',
        users: const [],
      );
    }
  }
}

final userListProvider = NotifierProvider<UserListNotifier, UserListState>(
  UserListNotifier.new,
);

// ─── Détail ──────────────────────────────────────────────────────────────────

class UserDetailNotifier extends Notifier<AsyncValue<UserModel>> {
  UserDetailNotifier(this.userId);

  final int userId;
  bool _disposed = false;

  @override
  AsyncValue<UserModel> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    Future.microtask(() => _load(userId));
    return const AsyncValue.loading();
  }

  Future<void> _load(int id) async {
    if (_disposed) return;
    state = const AsyncValue.loading();
    try {
      final user = await ref.read(userRepositoryProvider).show(id);
      if (_disposed) return;
      state = AsyncValue.data(user);
    } on ApiException catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    } on Exception catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> refresh() => _load(userId);

  /// Met à jour la fiche locale après une mutation.
  void update(UserModel user) {
    if (_disposed) return;
    state = AsyncValue.data(user);
  }
}

final userDetailProvider = NotifierProvider.family<UserDetailNotifier,
    AsyncValue<UserModel>, int>(UserDetailNotifier.new);

// ─── Actions (statut, rôles) ─────────────────────────────────────────────────

class UserActionNotifier extends Notifier<UserActionState> {
  @override
  UserActionState build() => const UserActionState.idle();

  void reset() => state = const UserActionState.idle();

  Future<UserModel?> updateStatus(int id, {required bool isActive}) async {
    if (state.isLoading) return null;
    state = const UserActionState(isLoading: true);
    try {
      final updated = await ref
          .read(userRepositoryProvider)
          .updateStatus(id, isActive: isActive);
      state = const UserActionState(
        isLoading: false,
        successMessage: 'Statut du compte mis à jour.',
      );
      return updated;
    } on ApiException catch (e) {
      state = UserActionState(
        isLoading: false,
        error: e.message,
        errorCode: e.code,
      );
      return null;
    } on Exception {
      state = const UserActionState(
        isLoading: false,
        error: 'Mise à jour du statut impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<UserModel?> updateRoles(int id, List<String> roles) async {
    if (state.isLoading) return null;
    state = const UserActionState(isLoading: true);
    try {
      final updated = await ref
          .read(userRepositoryProvider)
          .updateRoles(id, roles);
      state = const UserActionState(
        isLoading: false,
        successMessage: 'Rôles mis à jour avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      state = UserActionState(
        isLoading: false,
        error: e.message,
        errorCode: e.code,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const UserActionState(
        isLoading: false,
        error: 'Mise à jour des rôles impossible. Réessayez.',
      );
      return null;
    }
  }
}

final userActionProvider =
    NotifierProvider<UserActionNotifier, UserActionState>(
      UserActionNotifier.new,
    );

// ─── Formulaire de création/modification ─────────────────────────────────────

class UserFormNotifier extends Notifier<UserActionState> {
  @override
  UserActionState build() => const UserActionState.idle();

  void clearErrors() {
    state = state.copyWith(clearError: true, clearValidation: true);
  }

  Future<UserModel?> create(Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const UserActionState(isLoading: true);
    try {
      final user = await ref.read(userRepositoryProvider).create(data);
      state = const UserActionState(
        isLoading: false,
        successMessage: 'Utilisateur créé avec succès.',
      );
      return user;
    } on ApiException catch (e) {
      state = UserActionState(
        isLoading: false,
        error: e.isValidationError ? null : e.message,
        errorCode: e.code,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const UserActionState(
        isLoading: false,
        error: 'Création impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<UserModel?> update(int id, Map<String, dynamic> data) async {
    if (state.isLoading) return null;
    state = const UserActionState(isLoading: true);
    try {
      final user = await ref.read(userRepositoryProvider).update(id, data);
      state = const UserActionState(
        isLoading: false,
        successMessage: 'Utilisateur mis à jour avec succès.',
      );
      return user;
    } on ApiException catch (e) {
      state = UserActionState(
        isLoading: false,
        error: e.isValidationError ? null : e.message,
        errorCode: e.code,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const UserActionState(
        isLoading: false,
        error: 'Mise à jour impossible. Réessayez.',
      );
      return null;
    }
  }
}

final userFormProvider = NotifierProvider<UserFormNotifier, UserActionState>(
  UserFormNotifier.new,
);

import 'package:flutter/foundation.dart';

import '../../data/models/user_model.dart';

/// État de la liste paginée des utilisateurs.
@immutable
class UserListState {
  const UserListState({
    required this.users,
    required this.params,
    required this.isLoading,
    required this.isLoadingMore,
    required this.hasNextPage,
    required this.currentPage,
    required this.total,
    this.error,
    this.loadMoreError,
  });

  const UserListState.initial()
    : users = const [],
      params = const UserListParams(),
      isLoading = true,
      isLoadingMore = false,
      hasNextPage = false,
      currentPage = 1,
      total = 0,
      error = null,
      loadMoreError = null;

  final List<UserModel> users;
  final UserListParams params;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasNextPage;
  final int currentPage;
  final int total;
  final String? error;
  final String? loadMoreError;

  bool get isEmpty => !isLoading && error == null && users.isEmpty;

  UserListState copyWith({
    List<UserModel>? users,
    UserListParams? params,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasNextPage,
    int? currentPage,
    int? total,
    String? error,
    bool clearError = false,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return UserListState(
      users: users ?? this.users,
      params: params ?? this.params,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      currentPage: currentPage ?? this.currentPage,
      total: total ?? this.total,
      error: clearError ? null : (error ?? this.error),
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
    );
  }

  @override
  String toString() =>
      'UserListState(users: ${users.length}, isLoading: $isLoading, '
      'page: $currentPage, total: $total)';
}

/// État d'une action d'administration (formulaire, rôles, statut).
@immutable
class UserActionState {
  const UserActionState({
    required this.isLoading,
    this.error,
    this.errorCode,
    this.validationErrors,
    this.successMessage,
  });

  const UserActionState.idle()
    : isLoading = false,
      error = null,
      errorCode = null,
      validationErrors = null,
      successMessage = null;

  final bool isLoading;
  final String? error;
  final String? errorCode;
  final Map<String, List<String>>? validationErrors;
  final String? successMessage;

  bool get hasError => error != null;

  bool get hasValidationErrors =>
      validationErrors != null && validationErrors!.isNotEmpty;

  /// Erreur métier protégeant le dernier administrateur actif.
  bool get isLastAdminProtected => errorCode == 'LAST_ADMIN_PROTECTED';

  /// Erreur métier interdisant la modification de ses propres rôles.
  bool get isSelfRoleChangeForbidden =>
      errorCode == 'SELF_ROLE_CHANGE_FORBIDDEN';

  bool get isRoleNotAssignable => errorCode == 'ROLE_NOT_ASSIGNABLE';

  UserActionState copyWith({
    bool? isLoading,
    String? error,
    String? errorCode,
    bool clearError = false,
    Map<String, List<String>>? validationErrors,
    bool clearValidation = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return UserActionState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      validationErrors: clearValidation
          ? null
          : (validationErrors ?? this.validationErrors),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

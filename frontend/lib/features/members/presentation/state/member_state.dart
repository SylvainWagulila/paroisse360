import 'package:flutter/foundation.dart';

import '../../data/models/member_model.dart';

/// État de la liste paginée des membres.
@immutable
class MemberListState {
  const MemberListState({
    required this.members,
    required this.params,
    required this.isLoading,
    required this.isLoadingMore,
    required this.hasNextPage,
    required this.currentPage,
    required this.total,
    this.error,
    this.loadMoreError,
  });

  const MemberListState.initial()
    : members = const [],
      params = const MemberListParams(),
      isLoading = true,
      isLoadingMore = false,
      hasNextPage = false,
      currentPage = 1,
      total = 0,
      error = null,
      loadMoreError = null;

  final List<MemberModel> members;
  final MemberListParams params;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasNextPage;
  final int currentPage;
  final int total;
  final String? error;
  final String? loadMoreError;

  bool get isEmpty => !isLoading && error == null && members.isEmpty;

  MemberListState copyWith({
    List<MemberModel>? members,
    MemberListParams? params,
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
    return MemberListState(
      members: members ?? this.members,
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
      'MemberListState(members: ${members.length}, '
      'isLoading: $isLoading, page: $currentPage, total: $total)';
}

/// État d'une action sur un membre (archivage, restauration, sauvegarde).
@immutable
class MemberActionState {
  const MemberActionState({
    required this.isLoading,
    this.error,
    this.validationErrors,
    this.successMessage,
  });

  const MemberActionState.idle()
    : isLoading = false,
      error = null,
      validationErrors = null,
      successMessage = null;

  final bool isLoading;
  final String? error;
  final Map<String, List<String>>? validationErrors;
  final String? successMessage;

  bool get hasError => error != null;
  bool get hasValidationErrors =>
      validationErrors != null && validationErrors!.isNotEmpty;

  MemberActionState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    Map<String, List<String>>? validationErrors,
    bool clearValidation = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return MemberActionState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      validationErrors: clearValidation
          ? null
          : (validationErrors ?? this.validationErrors),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}


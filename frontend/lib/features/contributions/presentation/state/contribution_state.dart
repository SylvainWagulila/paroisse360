import 'package:flutter/foundation.dart';

import '../../data/models/contribution_model.dart';

/// État de la liste paginée des contributions.
@immutable
class ContributionListState {
  const ContributionListState({
    required this.contributions,
    required this.params,
    required this.isLoading,
    required this.isLoadingMore,
    required this.hasNextPage,
    required this.currentPage,
    required this.total,
    this.error,
    this.loadMoreError,
  });

  const ContributionListState.initial()
    : contributions = const [],
      params = const ContributionListParams(),
      isLoading = true,
      isLoadingMore = false,
      hasNextPage = false,
      currentPage = 1,
      total = 0,
      error = null,
      loadMoreError = null;

  final List<ContributionModel> contributions;
  final ContributionListParams params;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasNextPage;
  final int currentPage;
  final int total;
  final String? error;
  final String? loadMoreError;

  bool get isEmpty => !isLoading && error == null && contributions.isEmpty;

  ContributionListState copyWith({
    List<ContributionModel>? contributions,
    ContributionListParams? params,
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
    return ContributionListState(
      contributions: contributions ?? this.contributions,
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
      'ContributionListState(contributions: ${contributions.length}, '
      'isLoading: $isLoading, page: $currentPage, total: $total)';
}

/// État d'une action sur une contribution (création, mise à jour, annulation).
@immutable
class ContributionActionState {
  const ContributionActionState({
    required this.isLoading,
    this.error,
    this.validationErrors,
    this.successMessage,
  });

  const ContributionActionState.idle()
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

  String? firstFieldError(String field) {
    final errors = validationErrors?[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  ContributionActionState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    Map<String, List<String>>? validationErrors,
    bool clearValidation = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return ContributionActionState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      validationErrors: clearValidation
          ? null
          : (validationErrors ?? this.validationErrors),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}


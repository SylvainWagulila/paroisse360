import 'package:flutter/foundation.dart';

import '../../data/models/member_card_model.dart';
import '../../data/models/member_model.dart';
import '../../data/services/member_photo_picker_service.dart';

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

/// État de gestion de la photo d'un fidèle (sélection, prévisualisation, envoi, suppression).
@immutable
class MemberPhotoActionState {
  const MemberPhotoActionState({
    this.isPicking = false,
    this.isUploading = false,
    this.isDeleting = false,
    this.preview,
    this.error,
    this.successMessage,
  });

  const MemberPhotoActionState.idle()
      : isPicking = false,
        isUploading = false,
        isDeleting = false,
        preview = null,
        error = null,
        successMessage = null;

  final bool isPicking;
  final bool isUploading;
  final bool isDeleting;
  final PickedMemberPhoto? preview;
  final String? error;
  final String? successMessage;

  bool get isBusy => isPicking || isUploading || isDeleting;
  bool get hasPreview => preview != null;

  MemberPhotoActionState copyWith({
    bool? isPicking,
    bool? isUploading,
    bool? isDeleting,
    PickedMemberPhoto? preview,
    bool clearPreview = false,
    String? error,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return MemberPhotoActionState(
      isPicking: isPicking ?? this.isPicking,
      isUploading: isUploading ?? this.isUploading,
      isDeleting: isDeleting ?? this.isDeleting,
      preview: clearPreview ? null : (preview ?? this.preview),
      error: clearError ? null : (error ?? this.error),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// État de génération, sauvegarde et partage de la carte PDF d'un membre.
@immutable
class MemberCardPdfState {
  const MemberCardPdfState({
    this.isGenerating = false,
    this.isOpening = false,
    this.isSharing = false,
    this.savedCard,
    this.error,
    this.actionMessage,
  });

  const MemberCardPdfState.idle()
      : isGenerating = false,
        isOpening = false,
        isSharing = false,
        savedCard = null,
        error = null,
        actionMessage = null;

  final bool isGenerating;
  final bool isOpening;
  final bool isSharing;
  final SavedMemberCard? savedCard;
  final String? error;
  final String? actionMessage;

  bool get isBusy => isGenerating || isOpening || isSharing;
  bool get hasCard => savedCard != null;

  MemberCardPdfState copyWith({
    bool? isGenerating,
    bool? isOpening,
    bool? isSharing,
    SavedMemberCard? savedCard,
    bool clearSavedCard = false,
    String? error,
    bool clearError = false,
    String? actionMessage,
    bool clearActionMessage = false,
  }) {
    return MemberCardPdfState(
      isGenerating: isGenerating ?? this.isGenerating,
      isOpening: isOpening ?? this.isOpening,
      isSharing: isSharing ?? this.isSharing,
      savedCard: clearSavedCard ? null : (savedCard ?? this.savedCard),
      error: clearError ? null : (error ?? this.error),
      actionMessage:
          clearActionMessage ? null : (actionMessage ?? this.actionMessage),
    );
  }
}


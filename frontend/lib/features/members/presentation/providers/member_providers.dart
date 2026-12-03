import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/datasources/member_remote_data_source.dart';
import '../../data/models/member_card_model.dart';
import '../../data/models/member_model.dart';
import '../../data/repositories/member_repository_impl.dart';
import '../../data/services/member_card_file_service.dart';
import '../../data/services/member_photo_picker_service.dart';
import '../state/member_state.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

/// Source de données distante, réutilisable par les providers enfants.
final memberRemoteDataSourceProvider = Provider<MemberRemoteDataSource>((ref) {
  return MemberRemoteDataSource(ref.watch(dioProvider));
});

/// Repository Membres (injectable par les tests via override).
final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepositoryImpl(ref.watch(memberRemoteDataSourceProvider));
});

/// Service de sélection de photo depuis la galerie (injectable en test).
final memberPhotoPickerServiceProvider = Provider<MemberPhotoPickerService>(
  (ref) => DeviceMemberPhotoPickerService(),
);

/// Service de sauvegarde / ouverture / partage de la carte PDF (injectable en test).
final memberCardFileServiceProvider = Provider<MemberCardFileService>(
  (ref) => DeviceMemberCardFileService(),
);

/// Cache authentifié des octets de la photo d'un fidèle.
///
/// N'est appelé par l'UI que lorsque `member.hasPhoto == true`.
/// Invalidé automatiquement après upload ou suppression de la photo.
final memberPhotoProvider = FutureProvider.family<Uint8List, int>((
  ref,
  memberId,
) async {
  return ref.read(memberRepositoryProvider).fetchPhotoBytes(memberId);
});

// ─── Liste paginée ───────────────────────────────────────────────────────────

/// Notifier gérant la liste paginée des membres, la recherche, les filtres et
/// le chargement de pages supplémentaires.
class MemberListNotifier extends Notifier<MemberListState> {
  Timer? _debounce;
  bool _disposed = false;

  @override
  MemberListState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
    });
    // Chargement initial automatique.
    Future.microtask(load);
    return const MemberListState.initial();
  }

  /// Charge ou recharge la première page avec les paramètres courants.
  Future<void> load() async {
    if (_disposed) return;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      members: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );

    await _fetch(state.params.resetPage());
  }

  /// Recharge avec les mêmes paramètres (pull-to-refresh).
  Future<void> refresh() => load();

  /// Change les paramètres et recharge depuis la page 1.
  Future<void> applyParams(MemberListParams params) async {
    if (_disposed) return;
    _debounce?.cancel();
    state = state.copyWith(
      params: params.resetPage(),
      isLoading: true,
      clearError: true,
      clearLoadMoreError: true,
      members: const [],
      hasNextPage: false,
      currentPage: 1,
      total: 0,
    );
    await _fetch(params.resetPage());
  }

  /// Modifie uniquement la recherche avec debounce.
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
      members: const [],
      hasNextPage: false,
    );
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetch(newParams);
    });
  }

  /// Charge la page suivante si disponible.
  Future<void> loadMore() async {
    if (_disposed || !state.hasNextPage || state.isLoadingMore || state.isLoading) {
      return;
    }

    final nextPage = state.currentPage + 1;
    final nextParams = state.params.atPage(nextPage);

    state = state.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
    );

    try {
      final page = await ref
          .read(memberRepositoryProvider)
          .list(nextParams);

      if (_disposed) return;

      state = state.copyWith(
        members: [...state.members, ...page.members],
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

  /// Remplace un membre dans la liste locale après une modification.
  void replaceMember(MemberModel updated) {
    if (_disposed) return;
    final idx = state.members.indexWhere((m) => m.id == updated.id);
    if (idx < 0) return;
    final newList = [...state.members];
    var total = state.total;
    // Après archivage, si on affiche 'active', on retire le membre.
    if (state.params.status == 'active' && updated.isArchived) {
      newList.removeAt(idx);
      if (total > 0) total--;
    } else if (state.params.status == 'archived' && updated.isActive) {
      newList.removeAt(idx);
      if (total > 0) total--;
    } else {
      newList[idx] = updated;
    }
    state = state.copyWith(members: newList, total: total);
  }

  Future<void> _fetch(MemberListParams params) async {
    if (_disposed) return;
    try {
      final page = await ref.read(memberRepositoryProvider).list(params);
      if (_disposed) return;
      state = state.copyWith(
        members: page.members,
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
        members: const [],
      );
    } on Exception {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les membres. Réessayez.',
        members: const [],
      );
    }
  }
}

final memberListProvider =
    NotifierProvider<MemberListNotifier, MemberListState>(
  MemberListNotifier.new,
);

// ─── Fiche détaillée ─────────────────────────────────────────────────────────

class MemberDetailNotifier extends Notifier<AsyncValue<MemberModel>> {
  MemberDetailNotifier(this.memberId);

  final int memberId;
  bool _disposed = false;

  @override
  AsyncValue<MemberModel> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    Future.microtask(() => _load(memberId));
    return const AsyncValue.loading();
  }

  Future<void> _load(int id) async {
    if (_disposed) return;
    state = const AsyncValue.loading();
    try {
      final member = await ref.read(memberRepositoryProvider).show(id);
      if (_disposed) return;
      state = AsyncValue.data(member);
    } on ApiException catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    } on Exception catch (e) {
      if (_disposed) return;
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> refresh() => _load(memberId);

  /// Met à jour la fiche locale après une modification.
  void update(MemberModel member) {
    if (_disposed) return;
    state = AsyncValue.data(member);
  }
}

final memberDetailProvider = NotifierProvider.family<MemberDetailNotifier,
    AsyncValue<MemberModel>, int>(MemberDetailNotifier.new);

// ─── Action sur un membre ─────────────────────────────────────────────────────

/// Provider global d'état pour les actions (archivage, restauration, etc.)
/// partagé entre l'écran de liste et le détail.
class MemberActionNotifier extends Notifier<MemberActionState> {
  @override
  MemberActionState build() => const MemberActionState.idle();

  void reset() => state = const MemberActionState.idle();

  Future<MemberModel?> archive(int id, {String? reason}) async {
    state = const MemberActionState(isLoading: true);
    try {
      final updated = await ref
          .read(memberRepositoryProvider)
          .archive(id, reason: reason);
      state = const MemberActionState(
        isLoading: false,
        successMessage: 'Fidèle archivé avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      state = MemberActionState(
        isLoading: false,
        error: e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const MemberActionState(
        isLoading: false,
        error: 'Archivage impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<MemberModel?> restore(int id) async {
    state = const MemberActionState(isLoading: true);
    try {
      final updated = await ref
          .read(memberRepositoryProvider)
          .restore(id);
      state = const MemberActionState(
        isLoading: false,
        successMessage: 'Fidèle restauré avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      state = MemberActionState(isLoading: false, error: e.message);
      return null;
    } on Exception {
      state = const MemberActionState(
        isLoading: false,
        error: 'Restauration impossible. Réessayez.',
      );
      return null;
    }
  }
}

final memberActionProvider =
    NotifierProvider<MemberActionNotifier, MemberActionState>(
  MemberActionNotifier.new,
);

// ─── Formulaire de création/modification ─────────────────────────────────────

class MemberFormNotifier extends Notifier<MemberActionState> {
  @override
  MemberActionState build() => const MemberActionState.idle();

  void clearErrors() {
    state = state.copyWith(clearError: true, clearValidation: true);
  }

  Future<MemberModel?> create(Map<String, dynamic> data) async {
    state = const MemberActionState(isLoading: true);
    try {
      final member = await ref.read(memberRepositoryProvider).create(data);
      state = const MemberActionState(
        isLoading: false,
        successMessage: 'Fidèle créé avec succès.',
      );
      return member;
    } on ApiException catch (e) {
      state = MemberActionState(
        isLoading: false,
        error: e.isValidationError ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const MemberActionState(
        isLoading: false,
        error: 'Création impossible. Réessayez.',
      );
      return null;
    }
  }

  Future<MemberModel?> update(int id, Map<String, dynamic> data) async {
    state = const MemberActionState(isLoading: true);
    try {
      final member = await ref.read(memberRepositoryProvider).update(id, data);
      state = const MemberActionState(
        isLoading: false,
        successMessage: 'Fidèle mis à jour avec succès.',
      );
      return member;
    } on ApiException catch (e) {
      state = MemberActionState(
        isLoading: false,
        error: e.isValidationError ? null : e.message,
        validationErrors: e.validationErrors,
      );
      return null;
    } on Exception {
      state = const MemberActionState(
        isLoading: false,
        error: 'Mise à jour impossible. Réessayez.',
      );
      return null;
    }
  }
}

final memberFormProvider =
    NotifierProvider<MemberFormNotifier, MemberActionState>(
  MemberFormNotifier.new,
);

// ─── Photo du fidèle ──────────────────────────────────────────────────────────

class MemberPhotoActionNotifier extends Notifier<MemberPhotoActionState> {
  MemberPhotoActionNotifier(this.memberId);

  final int memberId;
  bool _disposed = false;

  @override
  MemberPhotoActionState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const MemberPhotoActionState.idle();
  }

  void clearMessages() {
    if (_disposed) return;
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  void cancelPreview() {
    if (_disposed || state.isUploading) return;
    state = state.copyWith(clearPreview: true, clearError: true);
  }

  Future<void> pickFromGallery() async {
    if (_disposed || state.isBusy) return;
    state = state.copyWith(
      isPicking: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final picked = await ref
          .read(memberPhotoPickerServiceProvider)
          .pickFromGallery();
      if (_disposed) return;
      if (picked == null) {
        state = state.copyWith(isPicking: false);
        return;
      }
      state = state.copyWith(
        isPicking: false,
        preview: picked,
      );
    } on MemberPhotoPickException catch (e) {
      if (_disposed) return;
      state = state.copyWith(isPicking: false, error: e.message);
    } on Exception {
      if (_disposed) return;
      state = state.copyWith(
        isPicking: false,
        error: 'Impossible de sélectionner la photo.',
      );
    }
  }

  Future<MemberModel?> uploadPreview() async {
    final preview = state.preview;
    if (_disposed || preview == null || state.isBusy) return null;

    state = state.copyWith(
      isUploading: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final updated = await ref.read(memberRepositoryProvider).uploadPhoto(
            memberId,
            filePath: preview.filePath,
            fileName: preview.fileName,
          );
      if (_disposed) return updated;

      ref.invalidate(memberPhotoProvider(memberId));
      ref.read(memberDetailProvider(memberId).notifier).update(updated);
      ref.read(memberListProvider.notifier).replaceMember(updated);

      state = const MemberPhotoActionState(
        successMessage: 'Photo mise à jour avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      if (_disposed) return null;
      final validationMsg = e.validationErrors?['photo']?.firstOrNull;
      state = state.copyWith(
        isUploading: false,
        error: validationMsg ?? e.message,
      );
      return null;
    } on Exception {
      if (_disposed) return null;
      state = state.copyWith(
        isUploading: false,
        error: 'Échec de l\'envoi de la photo. Réessayez.',
      );
      return null;
    }
  }

  Future<MemberModel?> deletePhoto() async {
    if (_disposed || state.isBusy) return null;

    state = state.copyWith(
      isDeleting: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final updated = await ref
          .read(memberRepositoryProvider)
          .deletePhoto(memberId);
      if (_disposed) return updated;

      ref.invalidate(memberPhotoProvider(memberId));
      ref.read(memberDetailProvider(memberId).notifier).update(updated);
      ref.read(memberListProvider.notifier).replaceMember(updated);

      state = const MemberPhotoActionState(
        successMessage: 'Photo supprimée avec succès.',
      );
      return updated;
    } on ApiException catch (e) {
      if (_disposed) return null;
      state = state.copyWith(isDeleting: false, error: e.message);
      return null;
    } on Exception {
      if (_disposed) return null;
      state = state.copyWith(
        isDeleting: false,
        error: 'Impossible de supprimer la photo. Réessayez.',
      );
      return null;
    }
  }
}

final memberPhotoActionProvider = NotifierProvider.family<
    MemberPhotoActionNotifier, MemberPhotoActionState, int>(
  MemberPhotoActionNotifier.new,
);

// ─── Carte de membre PDF ──────────────────────────────────────────────────────

class MemberCardPdfNotifier extends Notifier<MemberCardPdfState> {
  MemberCardPdfNotifier(this.memberId);

  final int memberId;
  bool _disposed = false;

  @override
  MemberCardPdfState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const MemberCardPdfState.idle();
  }

  void clearMessages() {
    if (_disposed) return;
    state = state.copyWith(clearError: true, clearActionMessage: true);
  }

  Future<SavedMemberCard?> generate({required String memberNumber}) async {
    if (_disposed || state.isBusy) return null;

    final fallbackFileName = MemberCardFileName.expectedFor(
      memberId: memberId,
      memberNumber: memberNumber,
    );

    state = state.copyWith(
      isGenerating: true,
      clearError: true,
      clearActionMessage: true,
    );

    try {
      final document = await ref
          .read(memberRepositoryProvider)
          .downloadCardPdf(memberId, fallbackFileName: fallbackFileName);
      if (_disposed) return null;

      final saved = await ref
          .read(memberCardFileServiceProvider)
          .save(document, fallbackFileName: fallbackFileName);
      if (_disposed) return saved;

      state = MemberCardPdfState(
        savedCard: saved,
        actionMessage: 'Carte PDF prête (${saved.fileName}).',
      );
      return saved;
    } on ApiException catch (e) {
      if (_disposed) return null;
      state = state.copyWith(isGenerating: false, error: e.message);
      return null;
    } on FileSystemException {
      if (_disposed) return null;
      state = state.copyWith(
        isGenerating: false,
        error:
            'Impossible d\'enregistrer la carte PDF. Vérifiez l\'espace de stockage disponible.',
      );
      return null;
    } on Exception {
      if (_disposed) return null;
      state = state.copyWith(
        isGenerating: false,
        error: 'Échec de la génération de la carte PDF. Réessayez.',
      );
      return null;
    }
  }

  Future<void> openCard() async {
    final saved = state.savedCard;
    if (_disposed || saved == null || state.isBusy) return;

    state = state.copyWith(
      isOpening: true,
      clearError: true,
      clearActionMessage: true,
    );

    final result = await ref.read(memberCardFileServiceProvider).open(saved);
    if (_disposed) return;

    if (result.isSuccess) {
      state = state.copyWith(isOpening: false);
    } else {
      state = state.copyWith(
        isOpening: false,
        error: result.message ?? 'Impossible d\'ouvrir la carte PDF.',
      );
    }
  }

  Future<void> shareCard({required String memberName}) async {
    final saved = state.savedCard;
    if (_disposed || saved == null || state.isBusy) return;

    state = state.copyWith(
      isSharing: true,
      clearError: true,
      clearActionMessage: true,
    );

    final result = await ref
        .read(memberCardFileServiceProvider)
        .share(saved, memberName: memberName);
    if (_disposed) return;

    switch (result.status) {
      case MemberCardFileActionStatus.success:
        state = state.copyWith(
          isSharing: false,
          actionMessage: 'Carte partagée.',
        );
      case MemberCardFileActionStatus.dismissed:
        state = state.copyWith(isSharing: false);
      case MemberCardFileActionStatus.unavailable:
      case MemberCardFileActionStatus.failure:
        state = state.copyWith(
          isSharing: false,
          error: result.message ?? 'Impossible de partager la carte PDF.',
        );
    }
  }
}

final memberCardPdfProvider =
    NotifierProvider.family<MemberCardPdfNotifier, MemberCardPdfState, int>(
  MemberCardPdfNotifier.new,
);


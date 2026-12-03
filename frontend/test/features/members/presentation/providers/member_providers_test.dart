import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/members/data/models/member_card_model.dart';
import 'package:paroisse360/features/members/data/models/member_model.dart';
import 'package:paroisse360/features/members/data/repositories/member_repository_impl.dart';
import 'package:paroisse360/features/members/presentation/providers/member_providers.dart';

class _FakeMemberRepository implements MemberRepository {
  Future<MemberPage> Function(MemberListParams params)? onList;
  Future<MemberModel> Function(int id)? onShow;
  Future<MemberModel> Function(Map<String, dynamic> data)? onCreate;
  Future<MemberModel> Function(int id, Map<String, dynamic> data)? onUpdate;
  Future<MemberModel> Function(int id, String? reason)? onArchive;
  Future<MemberModel> Function(int id)? onRestore;
  Future<Uint8List> Function(int id)? onFetchPhotoBytes;
  Future<MemberModel> Function(int id, String filePath, String fileName)?
      onUploadPhoto;
  Future<MemberModel> Function(int id)? onDeletePhoto;
  Future<MemberCardDocument> Function(int id, String fallbackFileName)?
      onDownloadCardPdf;

  final List<MemberListParams> listCalls = [];

  @override
  Future<MemberPage> list(MemberListParams params) async {
    listCalls.add(params);
    if (onList != null) return onList!(params);
    return const MemberPage(
      members: [],
      currentPage: 1,
      lastPage: 1,
      total: 0,
      perPage: 20,
    );
  }

  @override
  Future<MemberModel> show(int id) async {
    if (onShow != null) return onShow!(id);
    throw const ApiException(message: 'Non trouvé', statusCode: 404);
  }

  @override
  Future<MemberModel> create(Map<String, dynamic> data) async {
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<MemberModel> update(int id, Map<String, dynamic> data) async {
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<MemberModel> archive(int id, {String? reason}) async {
    if (onArchive != null) return onArchive!(id, reason);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<MemberModel> restore(int id) async {
    if (onRestore != null) return onRestore!(id);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<Uint8List> fetchPhotoBytes(int id) async {
    if (onFetchPhotoBytes != null) return onFetchPhotoBytes!(id);
    throw const ApiException(message: 'Aucune photo', statusCode: 404);
  }

  @override
  Future<MemberModel> uploadPhoto(
    int id, {
    required String filePath,
    required String fileName,
  }) async {
    if (onUploadPhoto != null) return onUploadPhoto!(id, filePath, fileName);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<MemberModel> deletePhoto(int id) async {
    if (onDeletePhoto != null) return onDeletePhoto!(id);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<MemberCardDocument> downloadCardPdf(
    int id, {
    required String fallbackFileName,
  }) async {
    if (onDownloadCardPdf != null) {
      return onDownloadCardPdf!(id, fallbackFileName);
    }
    throw const ApiException(message: 'Non configuré');
  }
}

MemberModel _member(int id, {String status = 'active'}) => MemberModel(
      id: id,
      memberNumber: 'MEM-${id.toString().padLeft(6, '0')}',
      lastName: 'NOM$id',
      firstName: 'Prenom$id',
      fullName: 'NOM$id Prenom$id',
      status: status,
      createdAt: '2026-01-01T10:00:00Z',
    );

Future<void> _flushMicrotasks() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late _FakeMemberRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = _FakeMemberRepository();
    container = ProviderContainer(
      overrides: [memberRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  group('MemberListNotifier', () {
    test('charge la première page au démarrage', () async {
      repo.onList = (params) async => MemberPage(
            members: [_member(1), _member(2)],
            currentPage: 1,
            lastPage: 2,
            total: 25,
            perPage: 20,
          );

      final initial = container.read(memberListProvider);
      expect(initial.isLoading, isTrue);

      await _flushMicrotasks();

      final loaded = container.read(memberListProvider);
      expect(loaded.isLoading, isFalse);
      expect(loaded.members, hasLength(2));
      expect(loaded.total, 25);
      expect(loaded.hasNextPage, isTrue);
      expect(loaded.error, isNull);
    });

    test('loadMore ajoute la page suivante sans dupliquer les appels', () async {
      final page2Completer = Completer<MemberPage>();
      repo.onList = (params) async {
        if (params.page == 1) {
          return MemberPage(
            members: [_member(1)],
            currentPage: 1,
            lastPage: 2,
            total: 2,
            perPage: 1,
          );
        }
        return page2Completer.future;
      };

      container.read(memberListProvider);
      await _flushMicrotasks();

      final notifier = container.read(memberListProvider.notifier);
      final f1 = notifier.loadMore();
      final f2 = notifier.loadMore(); // ignoré car déjà en cours

      expect(container.read(memberListProvider).isLoadingMore, isTrue);
      expect(repo.listCalls.where((p) => p.page == 2), hasLength(1));

      page2Completer.complete(
        MemberPage(
          members: [_member(2)],
          currentPage: 2,
          lastPage: 2,
          total: 2,
          perPage: 1,
        ),
      );
      await Future.wait([f1, f2]);

      final state = container.read(memberListProvider);
      expect(state.members.map((m) => m.id), [1, 2]);
      expect(state.isLoadingMore, isFalse);
      expect(state.hasNextPage, isFalse);
    });

    test('searchWithDebounce attend 400ms avant d’appeler l’API', () async {
      repo.onList = (params) async => MemberPage(
            members: params.search == 'Paul' ? [_member(10)] : [_member(1)],
            currentPage: 1,
            lastPage: 1,
            total: 1,
            perPage: 20,
          );

      container.read(memberListProvider);
      await _flushMicrotasks();
      expect(repo.listCalls, hasLength(1));

      final notifier = container.read(memberListProvider.notifier);
      notifier.searchWithDebounce('P');
      notifier.searchWithDebounce('Pa');
      notifier.searchWithDebounce('Paul');

      // Aucune nouvelle requête immédiate avant 400ms.
      expect(repo.listCalls, hasLength(1));

      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(repo.listCalls, hasLength(2));
      expect(repo.listCalls.last.search, 'Paul');
      expect(repo.listCalls.last.page, 1);
      expect(container.read(memberListProvider).members.single.id, 10);
    });

    test('refresh réinitialise à la page 1', () async {
      repo.onList = (params) async => MemberPage(
            members: [_member(params.page)],
            currentPage: params.page,
            lastPage: 2,
            total: 2,
            perPage: 1,
          );

      container.read(memberListProvider);
      await _flushMicrotasks();

      final notifier = container.read(memberListProvider.notifier);
      await notifier.loadMore();
      expect(container.read(memberListProvider).currentPage, 2);

      await notifier.refresh();
      expect(container.read(memberListProvider).currentPage, 1);
      expect(repo.listCalls.last.page, 1);
    });

    test('stocke le message d’erreur si le chargement initial échoue', () async {
      repo.onList = (_) async => throw const ApiException(
            message: 'Accès interdit.',
            statusCode: 403,
          );

      container.read(memberListProvider);
      await _flushMicrotasks();

      final state = container.read(memberListProvider);
      expect(state.isLoading, isFalse);
      expect(state.error, 'Accès interdit.');
      expect(state.members, isEmpty);
    });

    test('replaceMember retire un membre archivé de la liste active', () async {
      repo.onList = (_) async => MemberPage(
            members: [_member(1), _member(2)],
            currentPage: 1,
            lastPage: 1,
            total: 2,
            perPage: 20,
          );

      container.read(memberListProvider);
      await _flushMicrotasks();

      container
          .read(memberListProvider.notifier)
          .replaceMember(_member(1, status: 'archived'));

      final state = container.read(memberListProvider);
      expect(state.members.map((m) => m.id), [2]);
      expect(state.total, 1);
    });
  });

  group('MemberDetailNotifier', () {
    test('charge la fiche d’un fidèle par identifiant', () async {
      repo.onShow = (id) async => _member(id);

      expect(container.read(memberDetailProvider(7)).isLoading, isTrue);
      await _flushMicrotasks();

      final state = container.read(memberDetailProvider(7));
      expect(state.hasValue, isTrue);
      expect(state.value!.id, 7);
    });
  });

  group('MemberActionNotifier & MemberFormNotifier', () {
    test('archive et restore mettent à jour l’état d’action', () async {
      repo.onArchive = (id, reason) async => _member(id, status: 'archived');
      repo.onRestore = (id) async => _member(id, status: 'active');

      final actionNotifier = container.read(memberActionProvider.notifier);
      final archived = await actionNotifier.archive(3, reason: 'Départ');

      expect(archived?.isArchived, isTrue);
      expect(
        container.read(memberActionProvider).successMessage,
        'Fidèle archivé avec succès.',
      );

      final restored = await actionNotifier.restore(3);
      expect(restored?.isActive, isTrue);
      expect(
        container.read(memberActionProvider).successMessage,
        'Fidèle restauré avec succès.',
      );
    });

    test('create expose les erreurs de validation 422 par champ', () async {
      repo.onCreate = (_) async => throw const ApiException(
            message: 'Données invalides.',
            statusCode: 422,
            validationErrors: {
              'email': ['L\'adresse email est invalide.'],
            },
          );

      final result = await container
          .read(memberFormProvider.notifier)
          .create({'last_name': 'MBALA', 'first_name': 'Jean'});

      expect(result, isNull);
      final formState = container.read(memberFormProvider);
      expect(formState.error, isNull);
      expect(
        formState.validationErrors?['email'],
        ['L\'adresse email est invalide.'],
      );
    });
  });
}


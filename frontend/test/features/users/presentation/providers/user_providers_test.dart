import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/users/data/models/user_model.dart';
import 'package:paroisse360/features/users/data/repositories/user_repository_impl.dart';
import 'package:paroisse360/features/users/presentation/providers/user_providers.dart';

class _FakeUserRepository implements UserRepository {
  Future<UserPage> Function(UserListParams params)? onList;
  Future<List<UserRoleOption>> Function()? onRoles;
  Future<UserModel> Function(int id)? onShow;
  Future<UserModel> Function(Map<String, dynamic> data)? onCreate;
  Future<UserModel> Function(int id, Map<String, dynamic> data)? onUpdate;
  Future<UserModel> Function(int id, List<String> roles)? onUpdateRoles;
  Future<UserModel> Function(int id, bool isActive)? onUpdateStatus;

  final List<UserListParams> listCalls = [];

  @override
  Future<UserPage> list(UserListParams params) async {
    listCalls.add(params);
    if (onList != null) return onList!(params);
    return const UserPage(
      users: [],
      currentPage: 1,
      lastPage: 1,
      total: 0,
      perPage: 20,
    );
  }

  @override
  Future<List<UserRoleOption>> roles() async {
    if (onRoles != null) return onRoles!();
    return const [];
  }

  @override
  Future<UserModel> show(int id) async {
    if (onShow != null) return onShow!(id);
    throw const ApiException(message: 'Non trouvé', statusCode: 404);
  }

  @override
  Future<UserModel> create(Map<String, dynamic> data) async {
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<UserModel> update(int id, Map<String, dynamic> data) async {
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<UserModel> updateRoles(int id, List<String> roles) async {
    if (onUpdateRoles != null) return onUpdateRoles!(id, roles);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<UserModel> updateStatus(int id, {required bool isActive}) async {
    if (onUpdateStatus != null) return onUpdateStatus!(id, isActive);
    throw const ApiException(message: 'Non configuré');
  }
}

UserModel _user(
  int id, {
  bool isActive = true,
  List<String> roles = const ['secretaire'],
}) => UserModel(
  id: id,
  name: 'Utilisateur $id',
  username: 'user$id',
  email: 'user$id@paroisse.cd',
  isActive: isActive,
  roles: roles,
);

Future<void> _flushMicrotasks() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late _FakeUserRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = _FakeUserRepository();
    container = ProviderContainer(
      overrides: [userRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  group('UserListNotifier', () {
    test('charge la première page au démarrage', () async {
      repo.onList = (params) async => UserPage(
        users: [_user(1), _user(2)],
        currentPage: 1,
        lastPage: 2,
        total: 25,
        perPage: 20,
      );

      expect(container.read(userListProvider).isLoading, isTrue);
      await _flushMicrotasks();

      final loaded = container.read(userListProvider);
      expect(loaded.isLoading, isFalse);
      expect(loaded.users, hasLength(2));
      expect(loaded.total, 25);
      expect(loaded.hasNextPage, isTrue);
      expect(loaded.error, isNull);
    });

    test('loadMore ajoute la page suivante sans double appel', () async {
      final page2 = Completer<UserPage>();
      repo.onList = (params) async {
        if (params.page == 1) {
          return UserPage(
            users: [_user(1)],
            currentPage: 1,
            lastPage: 2,
            total: 2,
            perPage: 1,
          );
        }
        return page2.future;
      };

      container.read(userListProvider);
      await _flushMicrotasks();

      final notifier = container.read(userListProvider.notifier);
      final f1 = notifier.loadMore();
      final f2 = notifier.loadMore();

      expect(container.read(userListProvider).isLoadingMore, isTrue);
      expect(repo.listCalls.where((p) => p.page == 2), hasLength(1));

      page2.complete(
        UserPage(
          users: [_user(2)],
          currentPage: 2,
          lastPage: 2,
          total: 2,
          perPage: 1,
        ),
      );
      await Future.wait([f1, f2]);

      final state = container.read(userListProvider);
      expect(state.users.map((u) => u.id), [1, 2]);
      expect(state.hasNextPage, isFalse);
    });

    test('searchWithDebounce attend 400 ms avant l’appel API', () async {
      repo.onList = (params) async => UserPage(
        users: params.search == 'Marie' ? [_user(10)] : [_user(1)],
        currentPage: 1,
        lastPage: 1,
        total: 1,
        perPage: 20,
      );

      container.read(userListProvider);
      await _flushMicrotasks();
      expect(repo.listCalls, hasLength(1));

      final notifier = container.read(userListProvider.notifier);
      notifier.searchWithDebounce('M');
      notifier.searchWithDebounce('Ma');
      notifier.searchWithDebounce('Marie');

      expect(repo.listCalls, hasLength(1));
      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(repo.listCalls, hasLength(2));
      expect(repo.listCalls.last.search, 'Marie');
      expect(repo.listCalls.last.page, 1);
      expect(container.read(userListProvider).users.single.id, 10);
    });

    test('refresh réinitialise à la page 1', () async {
      repo.onList = (params) async => UserPage(
        users: [_user(params.page)],
        currentPage: params.page,
        lastPage: 2,
        total: 2,
        perPage: 1,
      );

      container.read(userListProvider);
      await _flushMicrotasks();

      final notifier = container.read(userListProvider.notifier);
      await notifier.loadMore();
      expect(container.read(userListProvider).currentPage, 2);

      await notifier.refresh();
      expect(container.read(userListProvider).currentPage, 1);
      expect(repo.listCalls.last.page, 1);
    });

    test('stocke le message d’erreur si le chargement échoue', () async {
      repo.onList = (_) async => throw const ApiException(
        message: 'Accès interdit.',
        statusCode: 403,
      );

      container.read(userListProvider);
      await _flushMicrotasks();

      final state = container.read(userListProvider);
      expect(state.isLoading, isFalse);
      expect(state.error, 'Accès interdit.');
      expect(state.users, isEmpty);
    });

    test('replaceUser retire un compte qui ne correspond plus au filtre', () async {
      const params = UserListParams(role: 'secretaire', isActive: true);
      repo.onList = (_) async => UserPage(
        users: [_user(1), _user(2)],
        currentPage: 1,
        lastPage: 1,
        total: 2,
        perPage: 20,
      );

      container.read(userListProvider);
      await _flushMicrotasks();
      await container.read(userListProvider.notifier).applyParams(params);
      await _flushMicrotasks();

      container
          .read(userListProvider.notifier)
          .replaceUser(_user(1, isActive: false));

      final state = container.read(userListProvider);
      expect(state.users.map((u) => u.id), [2]);
      expect(state.total, 1);
    });
  });

  group('UserDetailNotifier', () {
    test('charge la fiche par identifiant', () async {
      repo.onShow = (id) async => _user(id);

      expect(container.read(userDetailProvider(5)).isLoading, isTrue);
      await _flushMicrotasks();

      final state = container.read(userDetailProvider(5));
      expect(state.hasValue, isTrue);
      expect(state.value!.id, 5);
    });
  });

  group('UserActionNotifier', () {
    test('updateStatus met à jour l’état de succès', () async {
      repo.onUpdateStatus = (id, isActive) async =>
          _user(id, isActive: isActive);

      final updated = await container
          .read(userActionProvider.notifier)
          .updateStatus(9, isActive: false);

      expect(updated?.isActive, isFalse);
      expect(
        container.read(userActionProvider).successMessage,
        'Statut du compte mis à jour.',
      );
    });

    test('updateStatus expose LAST_ADMIN_PROTECTED', () async {
      repo.onUpdateStatus = (id, isActive) async => throw const ApiException(
        message: 'Le dernier administrateur actif ne peut pas être désactivé.',
        statusCode: 409,
        code: 'LAST_ADMIN_PROTECTED',
      );

      final updated = await container
          .read(userActionProvider.notifier)
          .updateStatus(1, isActive: false);

      expect(updated, isNull);
      final state = container.read(userActionProvider);
      expect(state.isLastAdminProtected, isTrue);
      expect(state.error, contains('dernier administrateur'));
    });

    test('updateRoles expose SELF_ROLE_CHANGE_FORBIDDEN', () async {
      repo.onUpdateRoles = (id, roles) async => throw const ApiException(
        message: 'Vous ne pouvez pas modifier vos propres rôles.',
        statusCode: 403,
        code: 'SELF_ROLE_CHANGE_FORBIDDEN',
      );

      final updated = await container
          .read(userActionProvider.notifier)
          .updateRoles(1, const ['tresorier']);

      expect(updated, isNull);
      expect(
        container.read(userActionProvider).isSelfRoleChangeForbidden,
        isTrue,
      );
    });
  });

  group('UserFormNotifier', () {
    test('create expose les erreurs de validation 422 par champ', () async {
      repo.onCreate = (_) async => throw const ApiException(
        message: 'Données invalides.',
        statusCode: 422,
        validationErrors: {
          'email': ['Cette adresse email est déjà utilisée.'],
        },
      );

      final result = await container
          .read(userFormProvider.notifier)
          .create({'name': 'Nouveau'});

      expect(result, isNull);
      final state = container.read(userFormProvider);
      expect(state.error, isNull);
      expect(state.hasValidationErrors, isTrue);
      expect(
        state.validationErrors?['email'],
        ['Cette adresse email est déjà utilisée.'],
      );
    });

    test('update retourne le compte modifié', () async {
      repo.onUpdate = (id, data) async => _user(id).copyWith(
        name: data['name'] as String,
      );

      final updated = await container
          .read(userFormProvider.notifier)
          .update(4, {'name': 'Nom Modifié'});

      expect(updated?.name, 'Nom Modifié');
      expect(
        container.read(userFormProvider).successMessage,
        'Utilisateur mis à jour avec succès.',
      );
    });

    test('une erreur réseau produit un message générique', () async {
      repo.onCreate = (_) async => throw Exception('boom');

      final result = await container
          .read(userFormProvider.notifier)
          .create({'name': 'X'});

      expect(result, isNull);
      expect(container.read(userFormProvider).error, 'Création impossible. Réessayez.');
    });
  });

  group('userRoleCatalogProvider', () {
    test('charge le catalogue via le repository', () async {
      repo.onRoles = () async => const [
        UserRoleOption(
          name: 'tresorier',
          permissions: ['contributions.view'],
          assignable: true,
        ),
      ];

      final options = await container.read(userRoleCatalogProvider.future);

      expect(options.single.name, 'tresorier');
    });
  });
}

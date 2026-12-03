import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/constants/app_routes.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/users/data/models/user_model.dart';
import 'package:paroisse360/features/users/data/repositories/user_repository_impl.dart';
import 'package:paroisse360/features/users/presentation/pages/user_detail_page.dart';
import 'package:paroisse360/features/users/presentation/pages/user_form_pages.dart';
import 'package:paroisse360/features/users/presentation/pages/user_list_page.dart';
import 'package:paroisse360/features/users/presentation/providers/user_providers.dart';
import 'package:paroisse360/features/users/presentation/widgets/user_role_widgets.dart';
import 'package:paroisse360/shared/widgets/paroisse_success_screen.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _WidgetFakeUserRepository implements UserRepository {
  Future<UserPage> Function(UserListParams params)? onList;
  Future<List<UserRoleOption>> Function()? onRoles;
  Future<UserModel> Function(int id)? onShow;
  Future<UserModel> Function(Map<String, dynamic> data)? onCreate;
  Future<UserModel> Function(int id, Map<String, dynamic> data)? onUpdate;
  Future<UserModel> Function(int id, List<String> roles)? onUpdateRoles;
  Future<UserModel> Function(int id, bool isActive)? onUpdateStatus;

  int listCalls = 0;
  int createCalls = 0;
  Map<String, dynamic>? lastCreatePayload;
  Map<String, dynamic>? lastUpdatePayload;
  List<String>? lastRoles;
  bool? lastStatus;

  @override
  Future<UserPage> list(UserListParams params) async {
    listCalls++;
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
    throw const ApiException(message: 'Introuvable', statusCode: 404);
  }

  @override
  Future<UserModel> create(Map<String, dynamic> data) async {
    createCalls++;
    lastCreatePayload = data;
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<UserModel> update(int id, Map<String, dynamic> data) async {
    lastUpdatePayload = data;
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<UserModel> updateRoles(int id, List<String> roles) async {
    lastRoles = roles;
    if (onUpdateRoles != null) return onUpdateRoles!(id, roles);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<UserModel> updateStatus(int id, {required bool isActive}) async {
    lastStatus = isActive;
    if (onUpdateStatus != null) return onUpdateStatus!(id, isActive);
    throw const ApiException(message: 'Non configuré');
  }
}

const _adminUser = AuthUser(
  id: 1,
  name: 'Admin Paroisse',
  email: 'admin@paroisse.cd',
  isActive: true,
  roles: ['admin_paroisse'],
  permissions: [
    'users.view',
    'users.create',
    'users.update',
    'users.deactivate',
    'users.manage_roles',
  ],
);

const _readOnlyUser = AuthUser(
  id: 2,
  name: 'Lecteur',
  email: 'lecteur@paroisse.cd',
  isActive: true,
  roles: ['tresorier'],
  permissions: ['users.view'],
);

const _noPermissionUser = AuthUser(
  id: 3,
  name: 'Sans Accès',
  email: 'sans@paroisse.cd',
  isActive: true,
  roles: ['tresorier'],
  permissions: ['contributions.view'],
);

const _sampleUser = UserModel(
  id: 10,
  name: 'Marie Kabila',
  username: 'mkabila',
  email: 'marie@paroisse.cd',
  phone: '+243810000010',
  isActive: true,
  roles: ['admin_paroisse'],
  permissions: ['users.view', 'users.create', 'members.view'],
  createdAt: '2025-01-10T09:00:00Z',
  lastLoginAt: '2026-11-30T08:15:00Z',
);

const _inactiveUser = UserModel(
  id: 11,
  name: 'Pierre Ilunga',
  username: 'pilunga',
  email: 'pierre@paroisse.cd',
  isActive: false,
  roles: ['secretaire'],
  permissions: ['members.view'],
);

const _roleCatalog = [
  UserRoleOption(
    name: 'admin_paroisse',
    permissions: ['users.view'],
    assignable: true,
  ),
  UserRoleOption(
    name: 'secretaire',
    permissions: ['members.view'],
    assignable: true,
  ),
  UserRoleOption(
    name: 'tresorier',
    permissions: ['contributions.view'],
    assignable: true,
  ),
];

Future<ProviderContainer> _pumpWithRouter(
  WidgetTester tester, {
  required Widget home,
  required AuthUser user,
  required _WidgetFakeUserRepository repo,
  String initialLocation = AppRoutes.users,
}) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(
        () => FixedAuthController(AuthState.authenticated(user)),
      ),
      userRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);

  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => const Scaffold(body: Text('Dashboard')),
      ),
      GoRoute(path: AppRoutes.users, builder: (context, state) => home),
      GoRoute(
        path: AppRoutes.userCreate,
        builder: (context, state) => const UserCreatePage(),
      ),
      GoRoute(
        path: '/admin/users/:id',
        builder: (context, state) => UserDetailPage(
          userId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/admin/users/:id/edit',
        builder: (context, state) => UserEditPage(
          userId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoutes.success,
        builder: (context, state) {
          final args = state.extra! as ParoisseSuccessArgs;
          return ParoisseSuccessScreen(
            title: args.title,
            message: args.message,
            icon: args.icon,
            accentColor: args.accentColor,
            animate: false,
            details: args.details,
            primaryActionLabel: args.primaryActionLabel,
            primaryActionIcon: args.primaryActionIcon,
            onPrimaryAction: () => args.onPrimaryAction(context),
            secondaryActionLabel: args.secondaryActionLabel,
            secondaryActionIcon: args.secondaryActionIcon,
            onSecondaryAction: args.onSecondaryAction != null
                ? () => args.onSecondaryAction!(context)
                : null,
          );
        },
      ),
    ],
  );

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

void main() {
  group('UserListPage', () {
    testWidgets('affiche la liste et le bouton Ajouter si autorisé', (
      tester,
    ) async {
      final repo = _WidgetFakeUserRepository()
        ..onList = ((_) async => const UserPage(
          users: [_sampleUser],
          currentPage: 1,
          lastPage: 1,
          total: 1,
          perPage: 20,
        ))
        ..onRoles = (() async => _roleCatalog);

      await _pumpWithRouter(
        tester,
        home: const UserListPage(),
        user: _adminUser,
        repo: repo,
      );

      expect(find.text('Utilisateurs'), findsOneWidget);
      expect(find.text('1 compte'), findsOneWidget);
      expect(find.text('Marie Kabila'), findsOneWidget);
      expect(find.text('mkabila'), findsOneWidget);
      expect(find.text('Ajouter'), findsOneWidget);
      expect(find.text('Actif'), findsOneWidget);
    });

    testWidgets('masque le bouton Ajouter sans users.create', (tester) async {
      final repo = _WidgetFakeUserRepository()
        ..onList = (_) async => const UserPage(
          users: [_sampleUser],
          currentPage: 1,
          lastPage: 1,
          total: 1,
          perPage: 20,
        );

      await _pumpWithRouter(
        tester,
        home: const UserListPage(),
        user: _readOnlyUser,
        repo: repo,
      );

      expect(find.text('Marie Kabila'), findsOneWidget);
      expect(find.text('Ajouter'), findsNothing);
    });

    testWidgets('bloque l’accès sans users.view', (tester) async {
      final repo = _WidgetFakeUserRepository();

      await _pumpWithRouter(
        tester,
        home: const UserListPage(),
        user: _noPermissionUser,
        repo: repo,
      );

      expect(find.text('Accès non autorisé'), findsOneWidget);
      expect(repo.listCalls, 0);
    });

    testWidgets('affiche l’erreur et permet de réessayer', (tester) async {
      var calls = 0;
      final repo = _WidgetFakeUserRepository()
        ..onList = (_) async {
          calls++;
          if (calls == 1) {
            throw const ApiException(message: 'Serveur indisponible.');
          }
          return const UserPage(
            users: [_sampleUser],
            currentPage: 1,
            lastPage: 1,
            total: 1,
            perPage: 20,
          );
        };

      await _pumpWithRouter(
        tester,
        home: const UserListPage(),
        user: _adminUser,
        repo: repo,
      );

      expect(find.text('Serveur indisponible.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('Marie Kabila'), findsOneWidget);
    });
  });

  group('UserDetailPage', () {
    testWidgets('affiche la fiche et permet de désactiver avec confirmation', (
      tester,
    ) async {
      final repo = _WidgetFakeUserRepository()
        ..onShow = ((_) async => _sampleUser)
        ..onUpdateStatus = ((id, isActive) async =>
            _sampleUser.copyWith(isActive: isActive));

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.userDetail(10),
        user: _adminUser,
        repo: repo,
      );

      expect(find.text('Fiche utilisateur'), findsOneWidget);
      expect(find.text('Marie Kabila'), findsWidgets);
      expect(find.text('+243810000010'), findsOneWidget);
      expect(find.text('Administrateur de la paroisse'), findsOneWidget);
      expect(find.byTooltip('Modifier'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Désactiver ce compte'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Désactiver ce compte'));
      await tester.pumpAndSettle();

      expect(find.text('Désactiver ce compte ?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Désactiver'),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.lastStatus, isFalse);
      expect(find.text('Compte inactif'), findsOneWidget);
      expect(find.text('Compte désactivé avec succès.'), findsOneWidget);
    });

    testWidgets('affiche le blocage LAST_ADMIN_PROTECTED', (tester) async {
      final repo = _WidgetFakeUserRepository()
        ..onShow = ((_) async => _sampleUser)
        ..onUpdateStatus = ((id, isActive) async => throw const ApiException(
          message: 'Le dernier administrateur actif ne peut pas être désactivé.',
          statusCode: 409,
          code: 'LAST_ADMIN_PROTECTED',
        ));

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.userDetail(10),
        user: _adminUser,
        repo: repo,
      );

      await tester.scrollUntilVisible(
        find.text('Désactiver ce compte'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Désactiver ce compte'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Désactiver'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Opération refusée'), findsOneWidget);
      expect(
        find.text('Le dernier administrateur actif ne peut pas être désactivé.'),
        findsOneWidget,
      );
    });

    testWidgets('masque les actions sans permissions', (tester) async {
      final repo = _WidgetFakeUserRepository()
        ..onShow = (_) async => _sampleUser;

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.userDetail(10),
        user: _readOnlyUser,
        repo: repo,
      );

      expect(find.text('Marie Kabila'), findsWidgets);
      expect(find.byTooltip('Modifier'), findsNothing);
      expect(find.text('Modifier les rôles'), findsNothing);
      expect(find.text('Désactiver ce compte'), findsNothing);
    });

    testWidgets('bloque la modification de ses propres rôles', (tester) async {
      final repo = _WidgetFakeUserRepository()
        ..onShow = ((_) async => _sampleUser.copyWith(id: _adminUser.id));

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.userDetail(_adminUser.id),
        user: _adminUser,
        repo: repo,
      );

      await tester.scrollUntilVisible(
        find.text('Vous ne pouvez pas modifier vos propres rôles.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(
        find.text('Vous ne pouvez pas modifier vos propres rôles.'),
        findsOneWidget,
      );
      expect(find.text('Modifier les rôles'), findsNothing);
    });

    testWidgets('permet de remplacer les rôles via la feuille dédiée', (
      tester,
    ) async {
      final repo = _WidgetFakeUserRepository()
        ..onShow = ((_) async => _inactiveUser)
        ..onRoles = (() async => _roleCatalog)
        ..onUpdateRoles = ((id, roles) async =>
            _inactiveUser.copyWith(roles: roles));

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.userDetail(11),
        user: _adminUser,
        repo: repo,
      );

      await tester.scrollUntilVisible(
        find.text('Modifier les rôles'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Modifier les rôles'));
      await tester.pumpAndSettle();

      expect(find.byType(UserRoleEditSheet), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(UserRoleEditSheet),
          matching: find.text('Secrétaire'),
        ),
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(UserRoleEditSheet),
          matching: find.text('Trésorier'),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(repo.lastRoles, ['tresorier']);
      expect(find.text('Rôles mis à jour avec succès.'), findsOneWidget);
    });
  });

  group('UserCreatePage & UserEditPage', () {
    testWidgets('valide les champs requis puis crée le compte', (tester) async {
      final repo = _WidgetFakeUserRepository()
        ..onRoles = (() async => _roleCatalog)
        ..onCreate = ((_) async => _sampleUser);

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.userCreate,
        user: _adminUser,
        repo: repo,
      );

      await tester.scrollUntilVisible(
        find.text('Créer le compte'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Créer le compte'));
      await tester.pumpAndSettle();

      expect(find.text('Le nom est requis.'), findsOneWidget);
      expect(find.text('L\'adresse email est requise.'), findsOneWidget);
      expect(find.text('Le mot de passe est requis.'), findsOneWidget);
      expect(repo.createCalls, 0);

      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Nom complet *'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom complet *'),
        'Nouveau Compte',
      );
      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Email *'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email *'),
        'nouveau@paroisse.cd',
      );
      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Mot de passe *'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mot de passe *'),
        'motdepasse123',
      );
      await tester.scrollUntilVisible(
        find.text('Secrétaire'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Secrétaire'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .ancestor(
              of: find.text('Secrétaire'),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(UserRoleSelector),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('Créer le compte'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Créer le compte'));
      await tester.pumpAndSettle();

      expect(repo.createCalls, 1);
      expect(repo.lastCreatePayload?['name'], 'Nouveau Compte');
      expect(repo.lastCreatePayload?['email'], 'nouveau@paroisse.cd');
      expect(repo.lastCreatePayload?['roles'], ['secretaire']);
      expect(repo.lastCreatePayload?['is_active'], isTrue);
      expect(find.byType(ParoisseSuccessScreen), findsOneWidget);
      expect(find.text('Utilisateur créé avec succès !'), findsOneWidget);
    });

    testWidgets('préremplit le formulaire et enregistre les modifications', (
      tester,
    ) async {
      final repo = _WidgetFakeUserRepository()
        ..onShow = ((_) async => _sampleUser)
        ..onUpdate = ((id, data) async =>
            _sampleUser.copyWith(name: data['name'] as String));

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.userEdit(10),
        user: _adminUser,
        repo: repo,
      );

      expect(find.text('Modifier l\'utilisateur'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Marie Kabila'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, 'mkabila'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom complet *'),
        'Marie K. Mise à Jour',
      );
      await tester.scrollUntilVisible(
        find.text('Enregistrer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatePayload?['name'], 'Marie K. Mise à Jour');
      expect(repo.lastUpdatePayload?['username'], 'mkabila');
      expect(repo.lastUpdatePayload?.containsKey('password'), isFalse);
      expect(find.byType(ParoisseSuccessScreen), findsOneWidget);
      expect(find.text('Utilisateur mis à jour !'), findsOneWidget);
    });
  });
}

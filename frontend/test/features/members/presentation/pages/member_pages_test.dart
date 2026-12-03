import 'dart:typed_data';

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
import 'package:paroisse360/features/members/data/models/member_card_model.dart';
import 'package:paroisse360/features/members/data/models/member_model.dart';
import 'package:paroisse360/features/members/data/repositories/member_repository_impl.dart';
import 'package:paroisse360/features/members/presentation/pages/member_detail_page.dart';
import 'package:paroisse360/features/members/presentation/pages/member_form_pages.dart';
import 'package:paroisse360/features/members/presentation/pages/member_list_page.dart';
import 'package:paroisse360/features/members/presentation/providers/member_providers.dart';
import 'package:paroisse360/shared/widgets/paroisse_success_screen.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _WidgetFakeMemberRepository implements MemberRepository {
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

  @override
  Future<MemberPage> list(MemberListParams params) async {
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
    throw const ApiException(message: 'Introuvable', statusCode: 404);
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

const _fullMemberUser = AuthUser(
  id: 1,
  name: 'Admin Paroisse',
  email: 'admin@paroisse.cd',
  isActive: true,
  roles: ['admin_paroisse'],
  permissions: [
    'members.view',
    'members.create',
    'members.update',
    'members.archive',
    'members.restore',
  ],
);

const _readOnlyUser = AuthUser(
  id: 2,
  name: 'Lecteur',
  email: 'lecteur@paroisse.cd',
  isActive: true,
  roles: ['tresorier'],
  permissions: ['members.view'],
);

const _noMemberPermissionUser = AuthUser(
  id: 3,
  name: 'Sans Accès',
  email: 'sans@paroisse.cd',
  isActive: true,
  roles: ['tresorier'],
  permissions: ['contributions.view'],
);

const _activeMember = MemberModel(
  id: 10,
  memberNumber: 'MEM-000010',
  lastName: 'KABONGO',
  postName: 'MBUYI',
  firstName: 'Pierre',
  fullName: 'KABONGO MBUYI Pierre',
  phone: '+243810000010',
  email: 'pierre@paroisse.cd',
  gender: 'male',
  birthDate: '1990-05-20',
  address: 'Kinshasa',
  registrationDate: '2024-01-10',
  notes: 'Chorale paroissiale',
  status: 'active',
  groups: [
    {'id': 1, 'name': 'Chorale'},
  ],
  createdAt: '2024-01-10T09:00:00Z',
);

const _archivedMember = MemberModel(
  id: 11,
  memberNumber: 'MEM-000011',
  lastName: 'ILUNGA',
  firstName: 'Claire',
  fullName: 'ILUNGA Claire',
  status: 'archived',
  archivedAt: '2025-02-01T10:00:00Z',
  archivedBy: 1,
  archivedByUser: {'id': 1, 'name': 'Admin Paroisse'},
  createdAt: '2022-01-10T09:00:00Z',
);

Future<ProviderContainer> _pumpWithRouter(
  WidgetTester tester, {
  required Widget home,
  required AuthUser user,
  required _WidgetFakeMemberRepository repo,
  String initialLocation = AppRoutes.members,
}) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(
        () => FixedAuthController(AuthState.authenticated(user)),
      ),
      memberRepositoryProvider.overrideWithValue(repo),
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
      GoRoute(
        path: AppRoutes.members,
        builder: (context, state) => home,
      ),
      GoRoute(
        path: AppRoutes.memberCreate,
        builder: (context, state) => const MemberCreatePage(),
      ),
      GoRoute(
        path: '/members/:id',
        builder: (context, state) => MemberDetailPage(
          memberId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/members/:id/edit',
        builder: (context, state) => MemberEditPage(
          memberId: int.parse(state.pathParameters['id']!),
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
  group('MemberListPage', () {
    testWidgets('affiche la liste des fidèles et le bouton Ajouter si autorisé', (
      tester,
    ) async {
      final repo = _WidgetFakeMemberRepository()
        ..onList = (_) async => const MemberPage(
              members: [_activeMember],
              currentPage: 1,
              lastPage: 1,
              total: 1,
              perPage: 20,
            );

      await _pumpWithRouter(
        tester,
        home: const MemberListPage(),
        user: _fullMemberUser,
        repo: repo,
      );

      expect(find.text('Fidèles'), findsOneWidget);
      expect(find.text('1 membre'), findsOneWidget);
      expect(find.text('KABONGO MBUYI Pierre'), findsOneWidget);
      expect(find.text('MEM-000010'), findsOneWidget);
      expect(find.text('+243810000010'), findsOneWidget);
      expect(find.text('Ajouter'), findsOneWidget);
    });

    testWidgets('masque le bouton Ajouter sans permission members.create', (
      tester,
    ) async {
      final repo = _WidgetFakeMemberRepository()
        ..onList = (_) async => const MemberPage(
              members: [_activeMember],
              currentPage: 1,
              lastPage: 1,
              total: 1,
              perPage: 20,
            );

      await _pumpWithRouter(
        tester,
        home: const MemberListPage(),
        user: _readOnlyUser,
        repo: repo,
      );

      expect(find.text('KABONGO MBUYI Pierre'), findsOneWidget);
      expect(find.text('Ajouter'), findsNothing);
    });

    testWidgets('bloque l’accès sans permission members.view', (tester) async {
      var listCalled = false;
      final repo = _WidgetFakeMemberRepository()
        ..onList = (_) async {
          listCalled = true;
          return const MemberPage(
            members: [],
            currentPage: 1,
            lastPage: 1,
            total: 0,
            perPage: 20,
          );
        };

      await _pumpWithRouter(
        tester,
        home: const MemberListPage(),
        user: _noMemberPermissionUser,
        repo: repo,
      );

      expect(find.text('Accès non autorisé'), findsOneWidget);
      expect(listCalled, isFalse);
    });

    testWidgets('affiche l’état d’erreur et permet de réessayer', (
      tester,
    ) async {
      var calls = 0;
      final repo = _WidgetFakeMemberRepository()
        ..onList = (_) async {
          calls++;
          if (calls == 1) {
            throw const ApiException(message: 'Serveur indisponible.');
          }
          return const MemberPage(
            members: [_activeMember],
            currentPage: 1,
            lastPage: 1,
            total: 1,
            perPage: 20,
          );
        };

      await _pumpWithRouter(
        tester,
        home: const MemberListPage(),
        user: _fullMemberUser,
        repo: repo,
      );

      expect(find.text('Serveur indisponible.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('KABONGO MBUYI Pierre'), findsOneWidget);
    });
  });

  group('MemberDetailPage', () {
    testWidgets('affiche la fiche complète et permet d’archiver selon permission', (
      tester,
    ) async {
      String? capturedReason;
      final repo = _WidgetFakeMemberRepository()
        ..onShow = ((_) async => _activeMember)
        ..onArchive = (id, reason) async {
          capturedReason = reason;
          return _activeMember.copyWith(
            status: 'archived',
            archivedAt: '2026-01-01T10:00:00Z',
          );
        };

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: '/members/10',
        user: _fullMemberUser,
        repo: repo,
      );

      expect(find.text('KABONGO MBUYI Pierre'), findsOneWidget);
      expect(find.text('Chorale'), findsOneWidget);
      expect(find.text('Chorale paroissiale'), findsOneWidget);
      expect(find.byTooltip('Modifier'), findsOneWidget);
      expect(find.text('Archiver ce fidèle'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Archiver ce fidèle'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Archiver ce fidèle'));
      await tester.pumpAndSettle();

      expect(find.text('Archiver ce fidèle ?'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Mutation');
      await tester.tap(find.text('Archiver'));
      await tester.pumpAndSettle();

      expect(capturedReason, 'Mutation');
      expect(find.byType(ParoisseSuccessScreen), findsOneWidget);
      expect(find.text('Fidèle archivé'), findsOneWidget);

      await tester.tap(find.text('Voir la fiche'));
      await tester.pumpAndSettle();

      expect(find.text('Archivé'), findsOneWidget);
      expect(find.text('Restaurer ce fidèle'), findsOneWidget);
    });

    testWidgets('permet de restaurer un membre archivé si autorisé', (
      tester,
    ) async {
      final repo = _WidgetFakeMemberRepository()
        ..onShow = ((_) async => _archivedMember)
        ..onRestore = (id) async => _archivedMember.copyWith(status: 'active');

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: '/members/11',
        user: _fullMemberUser,
        repo: repo,
      );

      expect(find.text('ILUNGA Claire'), findsOneWidget);
      expect(find.text('Par : Admin Paroisse'), findsOneWidget);
      expect(find.text('Restaurer ce fidèle'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Restaurer ce fidèle'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Restaurer ce fidèle'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restaurer'));
      await tester.pumpAndSettle();

      expect(find.byType(ParoisseSuccessScreen), findsOneWidget);
      expect(find.text('Fidèle restauré'), findsOneWidget);

      await tester.tap(find.text('Voir la fiche'));
      await tester.pumpAndSettle();

      expect(find.text('Actif'), findsOneWidget);
    });

    testWidgets('masque Modifier, Archiver et Restaurer sans permissions', (
      tester,
    ) async {
      final repo = _WidgetFakeMemberRepository()
        ..onShow = (_) async => _activeMember;

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: '/members/10',
        user: _readOnlyUser,
        repo: repo,
      );

      expect(find.text('KABONGO MBUYI Pierre'), findsOneWidget);
      expect(find.byTooltip('Modifier'), findsNothing);
      expect(find.text('Archiver ce fidèle'), findsNothing);
      expect(find.text('Restaurer ce fidèle'), findsNothing);
    });
  });

  group('MemberCreatePage & MemberEditPage', () {
    testWidgets('valide les champs requis et affiche les erreurs 422 serveur', (
      tester,
    ) async {
      var createCalls = 0;
      final repo = _WidgetFakeMemberRepository()
        ..onCreate = (_) async {
          createCalls++;
          throw const ApiException(
            message: 'Données invalides.',
            statusCode: 422,
            validationErrors: {
              'email': ['L\'adresse email est invalide.'],
            },
          );
        };

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: AppRoutes.memberCreate,
        user: _fullMemberUser,
        repo: repo,
      );

      // Soumission vide : validation Flutter bloque l'appel API.
      await tester.scrollUntilVisible(
        find.text('Enregistrer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(find.text('Le nom est requis.'), findsOneWidget);
      expect(find.text('Le prénom est requis.'), findsOneWidget);
      expect(createCalls, 0);

      // Remplir Nom + Prénom et soumettre -> API appelée -> erreur 422 email.
      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Nom *'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom *'),
        'MUKENDI',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Prénom *'),
        'Luc',
      );
      await tester.scrollUntilVisible(
        find.text('Enregistrer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(createCalls, 1);
      expect(find.text('L\'adresse email est invalide.'), findsOneWidget);
    });

    testWidgets('préremplit le formulaire de modification et affiche N° non modifiable', (
      tester,
    ) async {
      Map<String, dynamic>? sentPayload;
      final repo = _WidgetFakeMemberRepository()
        ..onShow = ((_) async => _activeMember)
        ..onUpdate = (id, data) async {
          sentPayload = data;
          return _activeMember.copyWith(firstName: data['first_name'] as String);
        };

      await _pumpWithRouter(
        tester,
        home: const SizedBox.shrink(),
        initialLocation: '/members/10/edit',
        user: _fullMemberUser,
        repo: repo,
      );

      expect(find.text('N° : MEM-000010'), findsOneWidget);
      expect(find.text('Non modifiable'), findsOneWidget);
      expect(find.text('KABONGO'), findsOneWidget);
      expect(find.text('Pierre'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Prénom *'),
        'Paul',
      );
      await tester.scrollUntilVisible(
        find.text('Enregistrer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      expect(sentPayload?['first_name'], 'Paul');
      expect(sentPayload?.containsKey('member_number'), isFalse);
      expect(find.byType(ParoisseSuccessScreen), findsOneWidget);
      expect(find.text('Fidèle mis à jour avec succès !'), findsOneWidget);

      await tester.tap(find.text('Voir la fiche'));
      await tester.pumpAndSettle();

      expect(find.text('Fiche fidèle'), findsOneWidget);
    });
  });
}


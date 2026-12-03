import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/app/providers/app_providers.dart';
import 'package:paroisse360/core/constants/app_routes.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/contributions/data/models/contribution_model.dart';
import 'package:paroisse360/features/contributions/data/repositories/contribution_repository_impl.dart';
import 'package:paroisse360/features/contributions/presentation/pages/contribution_detail_page.dart';
import 'package:paroisse360/features/contributions/presentation/pages/contribution_form_pages.dart';
import 'package:paroisse360/features/contributions/presentation/pages/contribution_list_page.dart';
import 'package:paroisse360/features/contributions/presentation/providers/contribution_providers.dart';
import 'package:paroisse360/features/members/data/models/member_card_model.dart';
import 'package:paroisse360/features/members/data/models/member_model.dart';
import 'package:paroisse360/features/members/data/repositories/member_repository_impl.dart';
import 'package:paroisse360/features/members/presentation/providers/member_providers.dart';
import 'package:paroisse360/shared/widgets/paroisse_success_screen.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _WidgetFakeContributionRepository implements ContributionRepository {
  Future<ContributionPage> Function(ContributionListParams params)? onList;
  Future<ContributionModel> Function(int id)? onShow;
  Future<ContributionModel> Function(Map<String, dynamic> data)? onCreate;
  Future<ContributionModel> Function(int id, Map<String, dynamic> data)?
      onUpdate;
  Future<ContributionModel> Function(int id, String reason)? onCancel;

  @override
  Future<ContributionPage> list(ContributionListParams params) async {
    if (onList != null) return onList!(params);
    return const ContributionPage(
      contributions: [],
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 0,
    );
  }

  @override
  Future<ContributionModel> show(int id) async {
    if (onShow != null) return onShow!(id);
    throw const ApiException(message: 'Introuvable', statusCode: 404);
  }

  @override
  Future<ContributionModel> create(Map<String, dynamic> data) async {
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<ContributionModel> update(int id, Map<String, dynamic> data) async {
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<ContributionModel> cancel(int id, {required String reason}) async {
    if (onCancel != null) return onCancel!(id, reason);
    throw const ApiException(message: 'Non configuré');
  }
}

class _WidgetFakeMemberRepository implements MemberRepository {
  @override
  Future<MemberPage> list(MemberListParams params) async {
    return MemberPage(
      members: [
        const MemberModel(
          id: 2,
          memberNumber: 'MEM-000002',
          lastName: 'Kabila',
          firstName: 'Marie',
          fullName: 'Kabila Marie',
          status: 'active',
          createdAt: '2026-12-01T00:00:00Z',
        ),
      ],
      currentPage: 1,
      lastPage: 1,
      perPage: 25,
      total: 1,
    );
  }

  @override
  Future<MemberModel> show(int id) => throw UnimplementedError();
  @override
  Future<MemberModel> create(Map<String, dynamic> data) =>
      throw UnimplementedError();
  @override
  Future<MemberModel> update(int id, Map<String, dynamic> data) =>
      throw UnimplementedError();
  @override
  Future<MemberModel> archive(int id, {String? reason}) =>
      throw UnimplementedError();
  @override
  Future<MemberModel> restore(int id) => throw UnimplementedError();
  @override
  Future<Uint8List> fetchPhotoBytes(int id) => throw UnimplementedError();
  @override
  Future<MemberModel> uploadPhoto(
    int id, {
    required String filePath,
    required String fileName,
  }) => throw UnimplementedError();
  @override
  Future<MemberModel> deletePhoto(int id) => throw UnimplementedError();
  @override
  Future<MemberCardDocument> downloadCardPdf(
    int id, {
    required String fallbackFileName,
  }) => throw UnimplementedError();
}

const _fullUser = AuthUser(
  id: 1,
  name: 'Trésorier Paroisse',
  email: 'tresorier@paroisse.cd',
  isActive: true,
  roles: ['tresorier'],
  permissions: [
    'contributions.view',
    'contributions.create',
    'contributions.update',
    'contributions.cancel',
    'members.view',
    'events.view',
  ],
);

const _readOnlyUser = AuthUser(
  id: 2,
  name: 'Lecteur',
  email: 'lecteur@paroisse.cd',
  isActive: true,
  roles: ['secretaire'],
  permissions: ['contributions.view'],
);

const _noPermUser = AuthUser(
  id: 3,
  name: 'Sans accès',
  email: 'no@paroisse.cd',
  isActive: true,
  roles: ['autre'],
  permissions: [],
);

ContributionModel _sampleContribution({
  int id = 1,
  String status = ContributionStatus.active,
  String amount = '150.50',
  String currencyCode = 'USD',
  ContributionMember? member = const ContributionMember(
    id: 2,
    memberNumber: 'MEM-000002',
    fullName: 'Kabila Marie',
    status: 'active',
  ),
}) {
  return ContributionModel(
    id: id,
    reference: 'CON-202612-00000$id',
    memberId: member?.id,
    member: member,
    categoryId: 1,
    category: const ContributionCategory(id: 1, name: 'Dîme', slug: 'tithe'),
    currencyId: currencyCode == 'CDF' ? 2 : 1,
    currency: ContributionCurrency(
      id: currencyCode == 'CDF' ? 2 : 1,
      code: currencyCode,
      name: currencyCode == 'CDF' ? 'Franc congolais' : 'Dollar américain',
      symbol: currencyCode == 'CDF' ? 'FC' : r'$',
    ),
    amount: amount,
    contributedAt: '2026-12-01T09:30:00Z',
    paymentMethod: ContributionPaymentMethod.cash,
    notes: 'Contribution mensuelle',
    recordedBy: 1,
    recordedByUser: const ContributionUser(id: 1, name: 'Trésorier Paroisse'),
    status: status,
    cancellationReason: status == ContributionStatus.cancelled ? 'Erreur' : null,
  );
}

Widget _buildRouterApp({
  required AuthUser user,
  required ContributionRepository contributionRepo,
  MemberRepository? memberRepo,
  required String initialLocation,
}) {
  final authRepo = FakeAuthRepository(user: user, storedToken: true);
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => const Scaffold(body: Text('Dashboard')),
      ),
      GoRoute(
        path: AppRoutes.contributions,
        builder: (_, _) => const ContributionListPage(),
      ),
      GoRoute(
        path: AppRoutes.contributionCreate,
        builder: (_, _) => const ContributionCreatePage(),
      ),
      GoRoute(
        path: '/contributions/:id',
        builder: (_, state) => ContributionDetailPage(
          contributionId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/contributions/:id/edit',
        builder: (_, state) => ContributionEditPage(
          contributionId: int.parse(state.pathParameters['id']!),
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

  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(authRepo),
      tokenStorageProvider.overrideWithValue(FakeTokenStorage(token: 't')),
      authControllerProvider.overrideWith(
        () => _TestAuthController(AuthState.authenticated(user)),
      ),
      contributionRepositoryProvider.overrideWithValue(contributionRepo),
      if (memberRepo != null)
        memberRepositoryProvider.overrideWithValue(memberRepo),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

class _TestAuthController extends AuthController {
  _TestAuthController(this._initial);
  final AuthState _initial;

  @override
  AuthState build() => _initial;
}

void main() {
  group('ContributionListPage', () {
    testWidgets('affiche la liste des contributions avec montants et devises séparés',
        (tester) async {
      final repo = _WidgetFakeContributionRepository()
        ..onList = (_) async => ContributionPage(
              contributions: [
                _sampleContribution(id: 1, amount: '150.50', currencyCode: 'USD'),
                _sampleContribution(
                  id: 2,
                  amount: '50000.00',
                  currencyCode: 'CDF',
                  member: null,
                ),
              ],
              currentPage: 1,
              lastPage: 1,
              perPage: 15,
              total: 2,
            );

      await tester.pumpWidget(
        _buildRouterApp(
          user: _fullUser,
          contributionRepo: repo,
          initialLocation: AppRoutes.contributions,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Contributions'), findsOneWidget);
      expect(find.text('150,50 USD'), findsOneWidget);
      expect(find.text('50\u00A0000 CDF'), findsOneWidget);
      expect(find.text('Kabila Marie'), findsOneWidget);
      expect(find.text('Contribution anonyme'), findsOneWidget);
      expect(find.text('Nouvelle contribution'), findsOneWidget);
    });

    testWidgets('masque le FAB si contributions.create est absent', (tester) async {
      final repo = _WidgetFakeContributionRepository();
      await tester.pumpWidget(
        _buildRouterApp(
          user: _readOnlyUser,
          contributionRepo: repo,
          initialLocation: AppRoutes.contributions,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nouvelle contribution'), findsNothing);
      expect(find.text('Aucune contribution enregistrée'), findsOneWidget);
    });

    testWidgets('refuse l\'accès si contributions.view est absent', (tester) async {
      final repo = _WidgetFakeContributionRepository();
      await tester.pumpWidget(
        _buildRouterApp(
          user: _noPermUser,
          contributionRepo: repo,
          initialLocation: AppRoutes.contributions,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Accès non autorisé'), findsOneWidget);
    });

    testWidgets('affiche l\'erreur et permet de réessayer', (tester) async {
      var calls = 0;
      final repo = _WidgetFakeContributionRepository()
        ..onList = (_) async {
          calls++;
          if (calls == 1) {
            throw const ApiException(message: 'Erreur réseau simulée');
          }
          return ContributionPage(
            contributions: [_sampleContribution()],
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: 1,
          );
        };

      await tester.pumpWidget(
        _buildRouterApp(
          user: _fullUser,
          contributionRepo: repo,
          initialLocation: AppRoutes.contributions,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Erreur réseau simulée'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('150,50 USD'), findsOneWidget);
    });
  });

  group('ContributionCreatePage & Success Screen', () {
    testWidgets('valide le montant et affiche ParoisseSuccessScreen après création',
        (tester) async {
      Map<String, dynamic>? submitted;
      final repo = _WidgetFakeContributionRepository()
        ..onCreate = (data) async {
          submitted = data;
          return _sampleContribution(id: 9, amount: data['amount'] as String);
        };

      await tester.pumpWidget(
        _buildRouterApp(
          user: _fullUser,
          contributionRepo: repo,
          memberRepo: _WidgetFakeMemberRepository(),
          initialLocation: AppRoutes.contributionCreate,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ex. 150.00'),
        '150,50',
      );

      final submitBtn = find.text('Enregistrer la contribution');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(submitted?['amount'], '150.50');
      expect(submitted?['currency_code'], 'USD');
      expect(submitted?['category_id'], 1);
      expect(submitted?['payment_method'], 'cash');

      expect(
        find.text('Contribution enregistrée avec succès !'),
        findsOneWidget,
      );
      expect(find.text('Voir les détails'), findsOneWidget);
      expect(find.text('Retour aux contributions'), findsOneWidget);
    });
  });

  group('ContributionDetailPage & Annulation', () {
    testWidgets('annule une contribution avec motif et affiche Success Screen',
        (tester) async {
      final repo = _WidgetFakeContributionRepository();
      repo.onShow = (id) async => _sampleContribution(id: id);
      repo.onCancel = (id, reason) async => _sampleContribution(
            id: id,
            status: ContributionStatus.cancelled,
          );

      await tester.pumpWidget(
        _buildRouterApp(
          user: _fullUser,
          contributionRepo: repo,
          initialLocation: AppRoutes.contributionDetail(1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CON-202612-000001'), findsOneWidget);
      final cancelBtn = find.text('Annuler la contribution');
      await tester.ensureVisible(cancelBtn);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ex. Erreur de saisie du montant…'),
        'Erreur de saisie',
      );
      await tester.tap(find.text('Confirmer l\'annulation'));
      await tester.pumpAndSettle();

      expect(find.text('Contribution annulée'), findsOneWidget);
      expect(find.text('Voir les détails'), findsOneWidget);
      expect(find.text('Retour aux contributions'), findsOneWidget);
    });
  });

  group('ContributionEditPage', () {
    testWidgets('bloque la modification d\'une contribution annulée',
        (tester) async {
      final repo = _WidgetFakeContributionRepository()
        ..onShow = (id) async => _sampleContribution(
              id: id,
              status: ContributionStatus.cancelled,
            );

      await tester.pumpWidget(
        _buildRouterApp(
          user: _fullUser,
          contributionRepo: repo,
          initialLocation: AppRoutes.contributionEdit(1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Modification impossible'), findsOneWidget);
      expect(
        find.text('Une contribution annulée ne peut plus être modifiée.'),
        findsOneWidget,
      );
    });
  });
}


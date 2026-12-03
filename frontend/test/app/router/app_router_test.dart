import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/app/router/app_router.dart';
import 'package:paroisse360/app/widgets/main_shell_scaffold.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/presentation/pages/login_page.dart';
import 'package:paroisse360/features/auth/presentation/pages/session_check_page.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/contributions/data/models/contribution_model.dart';
import 'package:paroisse360/features/contributions/data/repositories/contribution_repository_impl.dart';
import 'package:paroisse360/features/contributions/presentation/pages/contribution_list_page.dart';
import 'package:paroisse360/features/contributions/presentation/providers/contribution_providers.dart';
import 'package:paroisse360/features/dashboard/data/models/dashboard_model.dart';
import 'package:paroisse360/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:paroisse360/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:paroisse360/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:paroisse360/features/events/data/models/event_model.dart';
import 'package:paroisse360/features/events/data/repositories/event_repository_impl.dart';
import 'package:paroisse360/features/events/presentation/pages/event_list_page.dart';
import 'package:paroisse360/features/events/presentation/providers/event_providers.dart';
import 'package:paroisse360/features/expenses/data/models/expense_model.dart';
import 'package:paroisse360/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:paroisse360/features/expenses/presentation/pages/expense_list_page.dart';
import 'package:paroisse360/features/expenses/presentation/providers/expense_providers.dart';
import 'package:paroisse360/features/finances/presentation/pages/finances_page.dart';
import 'package:paroisse360/features/members/data/models/member_card_model.dart';
import 'package:paroisse360/features/members/data/models/member_model.dart';
import 'package:paroisse360/features/members/data/repositories/member_repository_impl.dart';
import 'package:paroisse360/features/members/presentation/pages/member_form_pages.dart';
import 'package:paroisse360/features/members/presentation/pages/member_list_page.dart';
import 'package:paroisse360/features/members/presentation/providers/member_providers.dart';
import 'package:paroisse360/features/reports/presentation/pages/financial_report_page.dart';
import 'package:paroisse360/features/splash/presentation/providers/splash_providers.dart';
import 'package:paroisse360/features/users/data/models/user_model.dart';
import 'package:paroisse360/features/users/data/repositories/user_repository_impl.dart';
import 'package:paroisse360/features/users/presentation/pages/user_list_page.dart';
import 'package:paroisse360/features/users/presentation/providers/user_providers.dart';

import '../../helpers/auth_test_doubles.dart';

class _CompletedSplashController extends SplashCompletedController {
  @override
  bool build() => true;
}

class _FakeMemberRepository implements MemberRepository {
  @override
  Future<MemberPage> list(MemberListParams params) async => const MemberPage(
        members: [],
        currentPage: 1,
        lastPage: 1,
        total: 0,
        perPage: 20,
      );

  @override
  Future<MemberModel> show(int id) async =>
      throw const ApiException(message: 'Introuvable', statusCode: 404);

  @override
  Future<MemberModel> create(Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<MemberModel> update(int id, Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<MemberModel> archive(int id, {String? reason}) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<MemberModel> restore(int id) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<Uint8List> fetchPhotoBytes(int id) async =>
      throw const ApiException(message: 'Aucune photo', statusCode: 404);

  @override
  Future<MemberModel> uploadPhoto(
    int id, {
    required String filePath,
    required String fileName,
  }) async => throw const ApiException(message: 'Non configuré');

  @override
  Future<MemberModel> deletePhoto(int id) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<MemberCardDocument> downloadCardPdf(
    int id, {
    required String fallbackFileName,
  }) async => throw const ApiException(message: 'Non configuré');
}

class _FakeEventRepository implements EventRepository {
  @override
  Future<EventPage> list(EventListParams params) async => const EventPage(
        events: [],
        currentPage: 1,
        lastPage: 1,
        total: 0,
        perPage: 20,
      );

  @override
  Future<EventModel> show(int id) async =>
      throw const ApiException(message: 'Introuvable', statusCode: 404);

  @override
  Future<EventModel> create(Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<EventModel> update(int id, Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<EventModel> cancel(int id, {String? reason}) async =>
      throw const ApiException(message: 'Non configuré');
}

class _FakeContributionRepository implements ContributionRepository {
  @override
  Future<ContributionPage> list(ContributionListParams params) async =>
      const ContributionPage(
        contributions: [],
        currentPage: 1,
        lastPage: 1,
        total: 0,
        perPage: 20,
      );

  @override
  Future<ContributionModel> show(int id) async =>
      throw const ApiException(message: 'Introuvable', statusCode: 404);

  @override
  Future<ContributionModel> create(Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<ContributionModel> update(int id, Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<ContributionModel> cancel(int id, {required String reason}) async =>
      throw const ApiException(message: 'Non configuré');
}

class _FakeExpenseRepository implements ExpenseRepository {
  @override
  Future<ExpensePage> list(ExpenseListParams params) async => const ExpensePage(
        expenses: [],
        currentPage: 1,
        lastPage: 1,
        total: 0,
        perPage: 20,
      );

  @override
  Future<ExpenseModel> show(int id) async =>
      throw const ApiException(message: 'Introuvable', statusCode: 404);

  @override
  Future<ExpenseModel> create(Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<ExpenseModel> update(int id, Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<ExpenseModel> cancel(int id, {required String reason}) async =>
      throw const ApiException(message: 'Non configuré');
}

class _FakeUserRepository implements UserRepository {
  @override
  Future<UserPage> list(UserListParams params) async => const UserPage(
    users: [],
    currentPage: 1,
    lastPage: 1,
    total: 0,
    perPage: 20,
  );

  @override
  Future<List<UserRoleOption>> roles() async => const [];

  @override
  Future<UserModel> show(int id) async =>
      throw const ApiException(message: 'Introuvable', statusCode: 404);

  @override
  Future<UserModel> create(Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<UserModel> update(int id, Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<UserModel> updateRoles(int id, List<String> roles) async =>
      throw const ApiException(message: 'Non configuré');

  @override
  Future<UserModel> updateStatus(int id, {required bool isActive}) async =>
      throw const ApiException(message: 'Non configuré');
}

class _FakeDashboardRepository implements DashboardRepository {
  @override
  Future<DashboardSummaryModel> summary(DashboardFilterParams params) async =>
      const DashboardSummaryModel(
        period: DashboardPeriodInfo(
          key: DashboardPeriodKey.currentMonth,
          start: '2026-12-01T00:00:00+00:00',
          end: '2026-12-31T23:59:59+00:00',
        ),
        access: DashboardAccess(
          members: true,
          events: true,
          contributions: true,
          expenses: true,
        ),
        members: DashboardMembersSummary(
          total: 12,
          active: 10,
          archived: 2,
          newInPeriod: 1,
        ),
        events: DashboardEventsSummary(
          upcoming: 2,
          inPeriod: 3,
          planned: 2,
          inProgress: 1,
          finished: 0,
          cancelled: 0,
        ),
      );

  @override
  Future<DashboardChartsModel> charts(
    DashboardFilterParams params, {
    String? groupBy,
  }) async =>
      const DashboardChartsModel(
        period: DashboardPeriodInfo(
          key: DashboardPeriodKey.currentMonth,
          start: '2026-12-01T00:00:00+00:00',
          end: '2026-12-31T23:59:59+00:00',
        ),
        groupBy: DashboardGroupBy.day,
        access: DashboardAccess(
          members: true,
          events: true,
          contributions: true,
          expenses: true,
        ),
        currencies: [],
        hasData: false,
      );

  @override
  Future<DashboardRecentActivitiesModel> recentActivities({
    int limit = 5,
  }) async =>
      const DashboardRecentActivitiesModel(
        canViewContributions: true,
        canViewExpenses: true,
      );

  @override
  Future<DashboardUpcomingEventsModel> upcomingEvents({
    int limit = 5,
  }) async =>
      const DashboardUpcomingEventsModel(events: []);
}

const _fullAccessUser = AuthUser(
  id: 10,
  name: 'Curé Admin',
  email: 'cure@paroisse.cd',
  isActive: true,
  roles: ['admin_paroisse'],
  permissions: [
    'members.view',
    'members.create',
    'events.view',
    'events.create',
    'contributions.view',
    'contributions.create',
    'expenses.view',
    'expenses.create',
    'reports.financial.export',
    'users.view',
  ],
);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester,
  AuthState authState,
) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(() => FixedAuthController(authState)),
      splashCompletedProvider.overrideWith(_CompletedSplashController.new),
      authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      memberRepositoryProvider.overrideWithValue(_FakeMemberRepository()),
      eventRepositoryProvider.overrideWithValue(_FakeEventRepository()),
      contributionRepositoryProvider.overrideWithValue(
        _FakeContributionRepository(),
      ),
      expenseRepositoryProvider.overrideWithValue(_FakeExpenseRepository()),
      dashboardRepositoryProvider.overrideWithValue(_FakeDashboardRepository()),
      userRepositoryProvider.overrideWithValue(_FakeUserRepository()),
    ],
  );
  addTearDown(container.dispose);

  final router = container.read(appRouterProvider);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    ),
  );

  return container;
}

void main() {
  testWidgets('un utilisateur authentifié arrive sur le tableau de bord', (
    tester,
  ) async {
    await _pumpApp(tester, AuthState.authenticated(testUser));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardPage), findsOneWidget);
    expect(find.byKey(DashboardPage.userNameKey), findsOneWidget);
  });

  testWidgets('un utilisateur non connecté arrive sur la connexion', (
    tester,
  ) async {
    await _pumpApp(tester, const AuthState.unauthenticated());
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byKey(LoginPage.emailFieldKey), findsOneWidget);
  });

  testWidgets('une session en vérification affiche l’écran de chargement', (
    tester,
  ) async {
    await _pumpApp(tester, const AuthState.initializing());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SessionCheckPage), findsOneWidget);
    expect(find.byKey(SessionCheckPage.loadingIndicatorKey), findsOneWidget);
  });

  group('Phase 9A — Navigation globale', () {
    testWidgets(
      'affiche la barre inférieure avec les 4 destinations et permet de naviguer',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);
        expect(find.byKey(MainShellScaffold.navHomeKey), findsOneWidget);
        expect(find.byKey(MainShellScaffold.navMembersKey), findsOneWidget);
        expect(find.byKey(MainShellScaffold.navEventsKey), findsOneWidget);
        expect(find.byKey(MainShellScaffold.navFinancesKey), findsOneWidget);
        expect(find.byType(DashboardPage), findsOneWidget);

        // Onglet Membres
        await tester.tap(find.byKey(MainShellScaffold.navMembersKey));
        await tester.pumpAndSettle();
        expect(find.byType(MemberListPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);

        // Onglet Activités (Événements)
        await tester.tap(find.byKey(MainShellScaffold.navEventsKey));
        await tester.pumpAndSettle();
        expect(find.byType(EventListPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);

        // Onglet Finances
        await tester.tap(find.byKey(MainShellScaffold.navFinancesKey));
        await tester.pumpAndSettle();
        expect(find.byType(FinancesPage), findsOneWidget);
        expect(find.byKey(FinancesPage.contributionsCardKey), findsOneWidget);
        expect(find.byKey(FinancesPage.expensesCardKey), findsOneWidget);
        expect(find.byKey(FinancesPage.reportsCardKey), findsOneWidget);

        // Retour sur Accueil
        await tester.tap(find.byKey(MainShellScaffold.navHomeKey));
        await tester.pumpAndSettle();
        expect(find.byType(DashboardPage), findsOneWidget);
      },
    );

    testWidgets(
      'préserve l’état des branches lors du changement d’onglet',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(MainShellScaffold.navMembersKey));
        await tester.pumpAndSettle();

        // Saisie dans la barre de recherche du module Membres
        final searchField = find.byType(TextField).first;
        await tester.enterText(searchField, 'Kabila');
        await tester.pump();

        // Aller sur Finances puis revenir sur Membres
        await tester.tap(find.byKey(MainShellScaffold.navFinancesKey));
        await tester.pumpAndSettle();
        expect(find.byType(FinancesPage), findsOneWidget);

        await tester.tap(find.byKey(MainShellScaffold.navMembersKey));
        await tester.pumpAndSettle();
        expect(find.text('Kabila'), findsOneWidget);
      },
    );

    testWidgets(
      'accède à Contributions et Dépenses depuis Finances et revient en arrière',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(MainShellScaffold.navFinancesKey));
        await tester.pumpAndSettle();

        // Ouvrir Contributions
        await tester.tap(find.byKey(FinancesPage.contributionsCardKey));
        await tester.pumpAndSettle();
        expect(find.byType(ContributionListPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsNothing);

        // Retour vers Finances
        await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
        await tester.pumpAndSettle();
        expect(find.byType(FinancesPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);

        // Ouvrir Dépenses
        await tester.tap(find.byKey(FinancesPage.expensesCardKey));
        await tester.pumpAndSettle();
        expect(find.byType(ExpenseListPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsNothing);

        // Retour vers Finances
        await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
        await tester.pumpAndSettle();
        expect(find.byType(FinancesPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 10B — accède au rapport PDF depuis Finances et revient en arrière',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(MainShellScaffold.navFinancesKey));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(FinancesPage.reportsCardKey));
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(FinancesPage.reportsCardKey));
        await tester.pumpAndSettle();

        expect(find.byType(FinancialReportPage), findsOneWidget);
        expect(find.text('Rapports financiers PDF'), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsNothing);

        await tester.tap(find.byKey(FinancialReportPage.backButtonKey));
        await tester.pumpAndSettle();

        expect(find.byType(FinancesPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 10B — un utilisateur limité aux rapports voit Finances et la carte Rapports',
      (tester) async {
        const reportsOnlyUser = AuthUser(
          id: 12,
          name: 'Auditeur',
          email: 'auditeur@paroisse.cd',
          isActive: true,
          roles: ['auditeur'],
          permissions: ['reports.financial.export'],
        );

        await _pumpApp(tester, AuthState.authenticated(reportsOnlyUser));
        await tester.pumpAndSettle();

        expect(find.byKey(MainShellScaffold.navFinancesKey), findsOneWidget);
        expect(find.byKey(MainShellScaffold.navMembersKey), findsNothing);
        expect(find.byKey(MainShellScaffold.navEventsKey), findsNothing);

        await tester.tap(find.byKey(MainShellScaffold.navFinancesKey));
        await tester.pumpAndSettle();

        expect(find.byKey(FinancesPage.reportsCardKey), findsOneWidget);
        expect(find.byKey(FinancesPage.contributionsCardKey), findsNothing);
        expect(find.byKey(FinancesPage.expensesCardKey), findsNothing);

        await tester.ensureVisible(find.byKey(FinancesPage.reportsCardKey));
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(FinancesPage.reportsCardKey));
        await tester.pumpAndSettle();
        expect(find.byType(FinancialReportPage), findsOneWidget);
      },
    );

    testWidgets(
      'masque la barre inférieure sur un formulaire secondaire et la réaffiche au retour',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(MainShellScaffold.navMembersKey));
        await tester.pumpAndSettle();

        // Ouvrir la création d'un membre
        await tester.tap(find.text('Ajouter'));
        await tester.pumpAndSettle();
        expect(find.byType(MemberCreatePage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsNothing);

        // Retour vers la liste des membres
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();
        expect(find.byType(MemberListPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);
      },
    );

    testWidgets(
      'respecte les permissions dans la barre inférieure et la page Finances',
      (tester) async {
        const contribOnlyUser = AuthUser(
          id: 11,
          name: 'Assistant Trésorerie',
          email: 'assistant@paroisse.cd',
          isActive: true,
          roles: ['tresorier'],
          permissions: ['contributions.view'],
        );

        await _pumpApp(tester, AuthState.authenticated(contribOnlyUser));
        await tester.pumpAndSettle();

        // Accueil et Finances visibles ; Membres et Activités masqués
        expect(find.byKey(MainShellScaffold.navHomeKey), findsOneWidget);
        expect(find.byKey(MainShellScaffold.navMembersKey), findsNothing);
        expect(find.byKey(MainShellScaffold.navEventsKey), findsNothing);
        expect(find.byKey(MainShellScaffold.navFinancesKey), findsOneWidget);

        // Sur Finances, seule Contributions est visible
        await tester.tap(find.byKey(MainShellScaffold.navFinancesKey));
        await tester.pumpAndSettle();
        expect(find.byKey(FinancesPage.contributionsCardKey), findsOneWidget);
        expect(find.byKey(FinancesPage.expensesCardKey), findsNothing);
      },
    );

    testWidgets(
      'Phase 9C — aucune icône dans la barre inférieure et aucun bouton retour sur Membres et Activités',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        // Barre inférieure purement typographique (aucune icône)
        final bottomNavFinder = find.byKey(MainShellScaffold.bottomNavKey);
        expect(bottomNavFinder, findsOneWidget);
        expect(
          find.descendant(
            of: bottomNavFinder,
            matching: find.byType(Icon),
          ),
          findsNothing,
        );

        // Onglet Membres : aucun bouton retour vers Dashboard
        await tester.tap(find.byKey(MainShellScaffold.navMembersKey));
        await tester.pumpAndSettle();
        expect(find.byType(MemberListPage), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

        // Onglet Activités : aucun bouton retour vers Dashboard
        await tester.tap(find.byKey(MainShellScaffold.navEventsKey));
        await tester.pumpAndSettle();
        expect(find.byType(EventListPage), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
      },
    );

    testWidgets(
      'Phase 9C — action rapide depuis Accueil ouvre la création et revient sur Accueil',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Ajouter un membre'));
        await tester.pumpAndSettle();
        expect(find.byType(MemberCreatePage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsNothing);

        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();
        expect(find.byType(DashboardPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);
      },
    );

    testWidgets(
      'Phase 11B — action rapide Utilisateurs ouvre l’administration et revient',
      (tester) async {
        await _pumpApp(tester, AuthState.authenticated(_fullAccessUser));
        await tester.pumpAndSettle();

        expect(find.text('Utilisateurs'), findsOneWidget);
        await tester.tap(find.text('Utilisateurs'));
        await tester.pumpAndSettle();

        expect(find.byType(UserListPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsNothing);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
        await tester.pumpAndSettle();

        expect(find.byType(DashboardPage), findsOneWidget);
        expect(find.byKey(MainShellScaffold.bottomNavKey), findsOneWidget);
      },
    );
  });
}

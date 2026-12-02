import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/contributions/data/models/contribution_model.dart';
import 'package:paroisse360/features/dashboard/data/models/dashboard_model.dart';
import 'package:paroisse360/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:paroisse360/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:paroisse360/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:paroisse360/features/events/data/models/event_model.dart';
import 'package:paroisse360/features/expenses/data/models/expense_model.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _FakeDashboardRepository implements DashboardRepository {
  int summaryCalls = 0;
  int chartsCalls = 0;
  int recentActivitiesCalls = 0;
  int upcomingEventsCalls = 0;
  DashboardFilterParams? lastSummaryParams;

  Future<DashboardSummaryModel> Function(DashboardFilterParams params)?
      onSummary;
  Future<DashboardChartsModel> Function(
    DashboardFilterParams params,
    String? groupBy,
  )? onCharts;
  Future<DashboardRecentActivitiesModel> Function(int limit)?
      onRecentActivities;
  Future<DashboardUpcomingEventsModel> Function(int limit)? onUpcomingEvents;

  @override
  Future<DashboardSummaryModel> summary(DashboardFilterParams params) async {
    summaryCalls++;
    lastSummaryParams = params;
    if (onSummary != null) return onSummary!(params);
    return _sampleSummary();
  }

  @override
  Future<DashboardChartsModel> charts(
    DashboardFilterParams params, {
    String? groupBy,
  }) async {
    chartsCalls++;
    if (onCharts != null) return onCharts!(params, groupBy);
    return _sampleCharts();
  }

  @override
  Future<DashboardRecentActivitiesModel> recentActivities({
    int limit = 5,
  }) async {
    recentActivitiesCalls++;
    if (onRecentActivities != null) return onRecentActivities!(limit);
    return _sampleRecentActivities();
  }

  @override
  Future<DashboardUpcomingEventsModel> upcomingEvents({int limit = 5}) async {
    upcomingEventsCalls++;
    if (onUpcomingEvents != null) return onUpcomingEvents!(limit);
    return _sampleUpcomingEvents();
  }
}

DashboardSummaryModel _sampleSummary({
  bool includeMembers = true,
  bool includeEvents = true,
  bool includeFinances = true,
}) {
  return DashboardSummaryModel(
    period: const DashboardPeriodInfo(
      key: DashboardPeriodKey.currentMonth,
      start: '2026-12-01T00:00:00+00:00',
      end: '2026-12-31T23:59:59+00:00',
    ),
    access: DashboardAccess(
      members: includeMembers,
      events: includeEvents,
      contributions: includeFinances,
      expenses: includeFinances,
    ),
    members: includeMembers
        ? const DashboardMembersSummary(
            total: 250,
            active: 230,
            archived: 20,
            newInPeriod: 6,
          )
        : null,
    events: includeEvents
        ? const DashboardEventsSummary(
            upcoming: 4,
            inPeriod: 12,
            planned: 5,
            inProgress: 2,
            finished: 4,
            cancelled: 1,
          )
        : null,
    finances: includeFinances
        ? const DashboardFinancesSummary(
            currencies: [
              DashboardCurrencySummary(
                currency: DashboardCurrencyInfo(
                  code: 'USD',
                  name: 'Dollar américain',
                  symbol: r'$',
                ),
                hasData: true,
                contributions: DashboardFinancialBucket(
                  total: '1500.00',
                  count: 8,
                  byCategory: [
                    DashboardCategoryBreakdown(
                      categoryId: 1,
                      name: 'Dîme',
                      slug: 'tithe',
                      total: '1000.00',
                      count: 5,
                    ),
                  ],
                ),
                expenses: DashboardFinancialBucket(
                  total: '450.00',
                  count: 3,
                  byCategory: [
                    DashboardCategoryBreakdown(
                      categoryId: 1,
                      name: 'Fonctionnement',
                      slug: 'operations',
                      total: '450.00',
                      count: 3,
                    ),
                  ],
                ),
                balance: '1050.00',
                changeContributions: '200.00',
                changeExpenses: '-50.00',
                changeBalance: '250.00',
              ),
              DashboardCurrencySummary(
                currency: DashboardCurrencyInfo(
                  code: 'CDF',
                  name: 'Franc congolais',
                  symbol: 'FC',
                ),
                hasData: true,
                contributions: DashboardFinancialBucket(
                  total: '500000.00',
                  count: 4,
                  byCategory: [],
                ),
                expenses: DashboardFinancialBucket(
                  total: '120000.00',
                  count: 2,
                  byCategory: [],
                ),
                balance: '380000.00',
              ),
            ],
          )
        : null,
  );
}

DashboardChartsModel _sampleCharts({bool hasData = true}) {
  return DashboardChartsModel(
    period: const DashboardPeriodInfo(
      key: DashboardPeriodKey.currentMonth,
      start: '2026-12-01T00:00:00+00:00',
      end: '2026-12-31T23:59:59+00:00',
    ),
    groupBy: DashboardGroupBy.day,
    access: const DashboardAccess(
      members: true,
      events: true,
      contributions: true,
      expenses: true,
    ),
    hasData: hasData,
    currencies: [
      DashboardCurrencyChart(
        currency: const DashboardCurrencyInfo(
          code: 'USD',
          name: 'Dollar américain',
          symbol: r'$',
        ),
        hasData: hasData,
        contributions: const [
          DashboardChartPoint(period: '2026-12-01', amount: '500.00', count: 2),
          DashboardChartPoint(period: '2026-12-02', amount: '1000.00', count: 6),
        ],
        expenses: const [
          DashboardChartPoint(period: '2026-12-01', amount: '200.00', count: 1),
          DashboardChartPoint(period: '2026-12-02', amount: '250.00', count: 2),
        ],
      ),
      DashboardCurrencyChart(
        currency: const DashboardCurrencyInfo(
          code: 'CDF',
          name: 'Franc congolais',
          symbol: 'FC',
        ),
        hasData: hasData,
        contributions: const [
          DashboardChartPoint(
            period: '2026-12-01',
            amount: '500000.00',
            count: 4,
          ),
        ],
        expenses: const [
          DashboardChartPoint(
            period: '2026-12-01',
            amount: '120000.00',
            count: 2,
          ),
        ],
      ),
    ],
  );
}

DashboardRecentActivitiesModel _sampleRecentActivities() {
  return DashboardRecentActivitiesModel(
    canViewContributions: true,
    canViewExpenses: true,
    contributions: [
      const ContributionModel(
        id: 1,
        reference: 'CON-202612-000001',
        categoryId: 1,
        currencyId: 1,
        amount: '150.00',
        paymentMethod: 'cash',
        contributedAt: '2026-12-01T10:00:00Z',
        status: 'active',
        member: ContributionMember(
          id: 10,
          memberNumber: 'MEM-000010',
          fullName: 'KABONGO Pierre',
          status: 'active',
        ),
        currency: ContributionCurrency(
          id: 1,
          code: 'USD',
          name: 'Dollar américain',
          symbol: r'$',
        ),
        category: ContributionCategory(id: 1, name: 'Dîme', slug: 'tithe'),
      ),
    ],
    expenses: [
      const ExpenseModel(
        id: 2,
        reference: 'EXP-202612-000001',
        categoryId: 1,
        currencyId: 1,
        label: 'Achat fournitures',
        amount: '45.00',
        paymentMethod: 'cash',
        spentAt: '2026-12-01T09:00:00Z',
        status: 'active',
        currency: ExpenseCurrency(
          id: 1,
          code: 'USD',
          name: 'Dollar américain',
          symbol: r'$',
        ),
        category: ExpenseCategory(
          id: 1,
          name: 'Fonctionnement',
          slug: 'operations',
        ),
      ),
    ],
  );
}

DashboardUpcomingEventsModel _sampleUpcomingEvents() {
  return const DashboardUpcomingEventsModel(
    events: [
      EventModel(
        id: 8,
        title: 'Culte dominical',
        startsAt: '2026-12-06T09:00:00Z',
        location: 'Grande Église',
        status: 'planned',
      ),
    ],
  );
}

Future<ProviderContainer> _pumpDashboard(
  WidgetTester tester, {
  required FakeAuthRepository authRepo,
  required _FakeDashboardRepository dashRepo,
  AuthUser user = testUser,
}) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(
        () => FixedAuthController(AuthState.authenticated(user)),
      ),
      authRepositoryProvider.overrideWithValue(authRepo),
      dashboardRepositoryProvider.overrideWithValue(dashRepo),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const DashboardPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

const _fullDashboardUser = AuthUser(
  id: 7,
  name: 'Marie Kabila',
  email: 'marie@paroisse.cd',
  isActive: true,
  roles: ['admin_paroisse', 'tresorier'],
  permissions: [
    'dashboard.view',
    'members.view',
    'members.create',
    'events.view',
    'events.create',
    'contributions.view',
    'contributions.create',
    'expenses.view',
    'expenses.create',
  ],
);

void main() {
  testWidgets('affiche les KPIs, finances USD/CDF séparées, événements et actions', (
    tester,
  ) async {
    final dashRepo = _FakeDashboardRepository();
    await _pumpDashboard(
      tester,
      authRepo: FakeAuthRepository(),
      dashRepo: dashRepo,
      user: _fullDashboardUser,
    );

    expect(find.byKey(DashboardPage.userNameKey), findsOneWidget);
    expect(find.text('Marie Kabila'), findsOneWidget);
    expect(find.text('Administrateur de la paroisse'), findsOneWidget);

    // Vue générale
    expect(find.text('250'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    // Finances USD affichées par défaut
    expect(find.text('Solde net (USD)'), findsNWidgets(2));
    expect(find.text('1\u00A0050,00 USD'), findsNWidgets(2));

    // Bascule vers CDF sans mélange de devises
    await tester.tap(find.text('CDF'));
    await tester.pumpAndSettle();
    expect(find.text('Solde net (CDF)'), findsNWidgets(2));
    expect(find.text('380\u00A0000 CDF'), findsNWidgets(2));

    // Événement à venir et opérations récentes
    expect(find.text('Culte dominical'), findsOneWidget);
    expect(find.text('KABONGO Pierre'), findsOneWidget);
    expect(find.text('Achat fournitures'), findsOneWidget);
  });

  testWidgets('demande confirmation puis déconnecte l’utilisateur', (
    tester,
  ) async {
    final authRepo = FakeAuthRepository();
    await _pumpDashboard(
      tester,
      authRepo: authRepo,
      dashRepo: _FakeDashboardRepository(),
    );

    await tester.tap(find.byKey(DashboardPage.logoutButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Se déconnecter ?'), findsOneWidget);

    await tester.tap(find.byKey(DashboardPage.logoutConfirmKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(authRepo.logoutCalls, 1);
  });

  testWidgets('respecte l’absence de permissions financières sans erreur globale', (
    tester,
  ) async {
    const secretaryUser = AuthUser(
      id: 20,
      name: 'Secrétaire Paroisse',
      email: 'sec@paroisse.cd',
      isActive: true,
      roles: ['secretaire'],
      permissions: ['dashboard.view', 'members.view', 'members.create', 'events.view'],
    );
    final dashRepo = _FakeDashboardRepository()
      ..onSummary = (_) async => _sampleSummary(includeFinances: false);

    await _pumpDashboard(
      tester,
      authRepo: FakeAuthRepository(),
      dashRepo: dashRepo,
      user: secretaryUser,
    );

    expect(dashRepo.summaryCalls, 1);
    expect(dashRepo.chartsCalls, 0);
    expect(dashRepo.recentActivitiesCalls, 0);
    expect(dashRepo.upcomingEventsCalls, 1);

    expect(find.text('250'), findsOneWidget);
    expect(find.text('Culte dominical'), findsOneWidget);
    expect(find.text('Ajouter un membre'), findsOneWidget);
    expect(find.text('Nouvelle contribution'), findsNothing);
    expect(find.text('Opérations récentes'), findsNothing);
  });

  testWidgets('affiche l’état d’erreur et permet de réessayer', (
    tester,
  ) async {
    var shouldFail = true;
    final dashRepo = _FakeDashboardRepository()
      ..onSummary = (_) async {
        if (shouldFail) {
          throw const ApiException(message: 'Serveur indisponible');
        }
        return _sampleSummary();
      };

    await _pumpDashboard(
      tester,
      authRepo: FakeAuthRepository(),
      dashRepo: dashRepo,
    );

    expect(find.text('Chargement impossible'), findsOneWidget);
    expect(find.text('Serveur indisponible'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('250'), findsOneWidget);
  });

  testWidgets('filtre par période déclenche un rechargement avec la période choisie', (
    tester,
  ) async {
    final dashRepo = _FakeDashboardRepository();
    await _pumpDashboard(
      tester,
      authRepo: FakeAuthRepository(),
      dashRepo: dashRepo,
    );

    expect(
      dashRepo.lastSummaryParams?.periodKey,
      DashboardPeriodKey.currentMonth,
    );

    await tester.tap(find.text('Mois préc.'));
    await tester.pumpAndSettle();

    expect(
      dashRepo.lastSummaryParams?.periodKey,
      DashboardPeriodKey.previousMonth,
    );
  });
}

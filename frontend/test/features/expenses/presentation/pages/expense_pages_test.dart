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
import 'package:paroisse360/features/events/data/models/event_model.dart';
import 'package:paroisse360/features/events/data/repositories/event_repository_impl.dart';
import 'package:paroisse360/features/events/presentation/providers/event_providers.dart';
import 'package:paroisse360/features/expenses/data/models/expense_model.dart';
import 'package:paroisse360/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:paroisse360/features/expenses/presentation/pages/expense_detail_page.dart';
import 'package:paroisse360/features/expenses/presentation/pages/expense_form_pages.dart';
import 'package:paroisse360/features/expenses/presentation/pages/expense_list_page.dart';
import 'package:paroisse360/features/expenses/presentation/providers/expense_providers.dart';
import 'package:paroisse360/shared/widgets/paroisse_success_screen.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _WidgetFakeExpenseRepository implements ExpenseRepository {
  Future<ExpensePage> Function(ExpenseListParams params)? onList;
  Future<ExpenseModel> Function(int id)? onShow;
  Future<ExpenseModel> Function(Map<String, dynamic> data)? onCreate;
  Future<ExpenseModel> Function(int id, Map<String, dynamic> data)? onUpdate;
  Future<ExpenseModel> Function(int id, String reason)? onCancel;

  @override
  Future<ExpensePage> list(ExpenseListParams params) async {
    if (onList != null) return onList!(params);
    return const ExpensePage(
      expenses: [],
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 0,
    );
  }

  @override
  Future<ExpenseModel> show(int id) async {
    if (onShow != null) return onShow!(id);
    throw const ApiException(message: 'Introuvable', statusCode: 404);
  }

  @override
  Future<ExpenseModel> create(Map<String, dynamic> data) async {
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<ExpenseModel> update(int id, Map<String, dynamic> data) async {
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<ExpenseModel> cancel(int id, {required String reason}) async {
    if (onCancel != null) return onCancel!(id, reason);
    throw const ApiException(message: 'Non configuré');
  }
}

class _WidgetFakeEventRepository implements EventRepository {
  @override
  Future<EventPage> list(EventListParams params) async => const EventPage(
    events: [],
    currentPage: 1,
    lastPage: 1,
    perPage: 25,
    total: 0,
  );

  @override
  Future<EventModel> show(int id) async =>
      throw const ApiException(message: 'Not implemented');

  @override
  Future<EventModel> create(Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Not implemented');

  @override
  Future<EventModel> update(int id, Map<String, dynamic> data) async =>
      throw const ApiException(message: 'Not implemented');

  @override
  Future<EventModel> cancel(int id, {String? reason}) async =>
      throw const ApiException(message: 'Not implemented');
}

class _TestAuthController extends AuthController {
  _TestAuthController(this._fixedState);

  final AuthState _fixedState;

  @override
  AuthState build() => _fixedState;
}

AuthUser _userWithPermissions(List<String> permissions) => AuthUser(
  id: 1,
  name: 'Trésorier Paroisse',
  email: 'tresorier@paroisse.test',
  isActive: true,
  roles: const ['tresorier'],
  permissions: permissions,
);

ExpenseModel _sampleExpense({
  int id = 10,
  String status = 'active',
  String amount = '250.00',
  String currencyCode = 'USD',
  String? cancellationReason,
}) {
  return ExpenseModel(
    id: id,
    reference: 'EXP-202612-0000$id',
    label: 'Facture eau et électricité',
    categoryId: 2,
    category: const ExpenseCategory(
      id: 2,
      name: 'Eau et électricité',
      slug: 'utilities',
    ),
    currencyId: currencyCode == 'CDF' ? 2 : 1,
    currency: ExpenseCurrency(
      id: currencyCode == 'CDF' ? 2 : 1,
      code: currencyCode,
      name: currencyCode == 'CDF' ? 'Franc congolais' : 'Dollar américain',
      symbol: currencyCode == 'CDF' ? 'FC' : r'$',
    ),
    amount: amount,
    spentAt: '2026-12-01T10:00:00+00:00',
    paymentMethod: 'cash',
    description: 'Paiement mensuel paroisse',
    recordedBy: 1,
    recordedByUser: const ExpenseUser(id: 1, name: 'Trésorier Paroisse'),
    status: status,
    cancellationReason: cancellationReason,
    createdAt: '2026-12-01T10:05:00+00:00',
  );
}

Widget _buildTestApp({
  required String initialLocation,
  required _WidgetFakeExpenseRepository repo,
  required List<String> permissions,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => const Scaffold(body: Text('Dashboard')),
      ),
      GoRoute(
        path: AppRoutes.expenses,
        builder: (_, _) => const ExpenseListPage(),
      ),
      GoRoute(
        path: AppRoutes.expenseCreate,
        builder: (_, _) => const ExpenseCreatePage(),
      ),
      GoRoute(
        path: '/expenses/:id',
        builder: (_, state) => ExpenseDetailPage(
          expenseId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/expenses/:id/edit',
        builder: (_, state) => ExpenseEditPage(
          expenseId: int.parse(state.pathParameters['id']!),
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
      tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
      authControllerProvider.overrideWith(
        () => _TestAuthController(
          AuthState.authenticated(_userWithPermissions(permissions)),
        ),
      ),
      expenseRepositoryProvider.overrideWithValue(repo),
      eventRepositoryProvider.overrideWithValue(_WidgetFakeEventRepository()),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets('ExpenseListPage renders list and respects permissions', (
    tester,
  ) async {
    final repo = _WidgetFakeExpenseRepository();
    repo.onList = (_) async => ExpensePage(
      expenses: [
        _sampleExpense(id: 10, amount: '250.00', currencyCode: 'USD'),
        _sampleExpense(id: 11, amount: '120000.00', currencyCode: 'CDF'),
      ],
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 2,
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialLocation: AppRoutes.expenses,
        repo: repo,
        permissions: const ['expenses.view', 'expenses.create'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dépenses'), findsOneWidget);
    expect(find.text('2 dépenses'), findsOneWidget);
    expect(find.text('250,00 USD'), findsOneWidget);
    expect(find.text('120\u00A0000 CDF'), findsOneWidget);
    expect(find.text('Nouvelle dépense'), findsOneWidget);
  });

  testWidgets('ExpenseListPage blocks access without expenses.view', (
    tester,
  ) async {
    final repo = _WidgetFakeExpenseRepository();

    await tester.pumpWidget(
      _buildTestApp(
        initialLocation: AppRoutes.expenses,
        repo: repo,
        permissions: const [],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Accès non autorisé'), findsOneWidget);
  });

  testWidgets('ExpenseListPage shows empty state', (tester) async {
    final repo = _WidgetFakeExpenseRepository();
    repo.onList = (_) async => const ExpensePage(
      expenses: [],
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 0,
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialLocation: AppRoutes.expenses,
        repo: repo,
        permissions: const ['expenses.view'],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aucune dépense enregistrée'), findsOneWidget);
  });

  testWidgets('ExpenseListPage shows error state with retry', (tester) async {
    final repo = _WidgetFakeExpenseRepository();
    repo.onList = (_) async => throw const ApiException(
      message: 'Erreur réseau simulée',
      statusCode: 500,
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialLocation: AppRoutes.expenses,
        repo: repo,
        permissions: const ['expenses.view'],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Erreur réseau simulée'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('ExpenseCreatePage validates and navigates to Success Screen', (
    tester,
  ) async {
    final repo = _WidgetFakeExpenseRepository();
    Map<String, dynamic>? sentPayload;
    repo.onCreate = (data) async {
      sentPayload = data;
      return _sampleExpense(id: 22, amount: data['amount'] as String);
    };

    await tester.pumpWidget(
      _buildTestApp(
        initialLocation: AppRoutes.expenseCreate,
        repo: repo,
        permissions: const ['expenses.view', 'expenses.create'],
      ),
    );
    await tester.pumpAndSettle();

    // Submit empty form -> validation messages shown.
    await tester.ensureVisible(find.text('Enregistrer la dépense'));
    await tester.tap(find.text('Enregistrer la dépense'));
    await tester.pumpAndSettle();
    expect(find.text('Le libellé de la dépense est requis.'), findsOneWidget);
    expect(find.text('Le montant est requis.'), findsOneWidget);

    // Fill valid label and amount.
    await tester.enterText(
      find.byType(TextFormField).first,
      'Facture SNEL Décembre',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '175,50');
    await tester.ensureVisible(find.text('Enregistrer la dépense'));
    await tester.tap(find.text('Enregistrer la dépense'));
    await tester.pumpAndSettle();

    expect(sentPayload?['label'], 'Facture SNEL Décembre');
    expect(sentPayload?['amount'], '175.50');
    expect(sentPayload?['currency_code'], 'USD');
    expect(find.text('Dépense enregistrée avec succès !'), findsOneWidget);
  });

  testWidgets('ExpenseDetailPage displays details and cancels with reason', (
    tester,
  ) async {
    final repo = _WidgetFakeExpenseRepository();
    repo.onShow = (id) async => _sampleExpense(id: id);
    repo.onCancel = (id, reason) async => _sampleExpense(
      id: id,
      status: 'cancelled',
      cancellationReason: reason,
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialLocation: AppRoutes.expenseDetail(10),
        repo: repo,
        permissions: const [
          'expenses.view',
          'expenses.update',
          'expenses.cancel',
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('EXP-202612-000010'), findsOneWidget);
    expect(find.text('250,00 USD'), findsNWidgets(2));
    expect(find.text('Trésorier Paroisse'), findsOneWidget);

    await tester.ensureVisible(find.text('Annuler la dépense'));
    await tester.tap(find.text('Annuler la dépense'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Double saisie');
    await tester.tap(find.text('Confirmer l\'annulation'));
    await tester.pumpAndSettle();

    expect(find.text('Dépense annulée'), findsOneWidget);
  });

  testWidgets('ExpenseEditPage blocks cancelled expenses', (tester) async {
    final repo = _WidgetFakeExpenseRepository();
    repo.onShow = (id) async => _sampleExpense(id: id, status: 'cancelled');

    await tester.pumpWidget(
      _buildTestApp(
        initialLocation: AppRoutes.expenseEdit(10),
        repo: repo,
        permissions: const ['expenses.view', 'expenses.update'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Modification impossible'), findsOneWidget);
  });
}


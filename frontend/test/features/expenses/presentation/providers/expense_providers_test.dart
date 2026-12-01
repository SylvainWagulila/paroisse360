import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/expenses/data/models/expense_model.dart';
import 'package:paroisse360/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:paroisse360/features/expenses/presentation/providers/expense_providers.dart';

class _FakeExpenseRepository implements ExpenseRepository {
  Future<ExpensePage> Function(ExpenseListParams params)? onList;
  Future<ExpenseModel> Function(int id)? onShow;
  Future<ExpenseModel> Function(Map<String, dynamic> data)? onCreate;
  Future<ExpenseModel> Function(int id, Map<String, dynamic> data)? onUpdate;
  Future<ExpenseModel> Function(int id, String reason)? onCancel;

  @override
  Future<ExpensePage> list(ExpenseListParams params) async =>
      onList != null
          ? onList!(params)
          : const ExpensePage(
              expenses: [],
              currentPage: 1,
              lastPage: 1,
              perPage: 15,
              total: 0,
            );

  @override
  Future<ExpenseModel> show(int id) async =>
      onShow != null ? onShow!(id) : throw const ApiException(message: '404');

  @override
  Future<ExpenseModel> create(Map<String, dynamic> data) async =>
      onCreate != null
          ? onCreate!(data)
          : throw const ApiException(message: 'not configured');

  @override
  Future<ExpenseModel> update(int id, Map<String, dynamic> data) async =>
      onUpdate != null
          ? onUpdate!(id, data)
          : throw const ApiException(message: 'not configured');

  @override
  Future<ExpenseModel> cancel(int id, {required String reason}) async =>
      onCancel != null
          ? onCancel!(id, reason)
          : throw const ApiException(message: 'not configured');
}

ExpenseModel _sampleExpense({int id = 1, String status = 'active'}) =>
    ExpenseModel(
      id: id,
      reference: 'EXP-202612-00000$id',
      label: 'Dépense #$id',
      categoryId: 1,
      category: const ExpenseCategory(
        id: 1,
        name: 'Fonctionnement',
        slug: 'operations',
      ),
      currencyId: 1,
      currency: const ExpenseCurrency(
        id: 1,
        code: 'USD',
        name: 'Dollar américain',
        symbol: r'$',
      ),
      amount: '100.00',
      spentAt: '2026-12-01T10:00:00Z',
      paymentMethod: 'cash',
      status: status,
    );

void main() {
  test('ExpenseListNotifier loads pages, paginates and replaces items', () async {
    final repo = _FakeExpenseRepository();
    repo.onList = (params) async {
      if (params.page == 1) {
        return ExpensePage(
          expenses: [_sampleExpense(id: 1)],
          currentPage: 1,
          lastPage: 2,
          perPage: 1,
          total: 2,
        );
      }
      return ExpensePage(
        expenses: [_sampleExpense(id: 2)],
        currentPage: 2,
        lastPage: 2,
        perPage: 1,
        total: 2,
      );
    };

    final container = ProviderContainer(
      overrides: [expenseRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    container.read(expenseListProvider);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    var state = container.read(expenseListProvider);
    expect(state.expenses, hasLength(1));
    expect(state.hasNextPage, isTrue);

    await container.read(expenseListProvider.notifier).loadMore();
    state = container.read(expenseListProvider);
    expect(state.expenses, hasLength(2));
    expect(state.hasNextPage, isFalse);

    container.read(expenseListProvider.notifier).replaceExpense(
      _sampleExpense(id: 1, status: 'cancelled'),
    );
    state = container.read(expenseListProvider);
    expect(state.expenses.first.isCancelled, isTrue);
  });

  test('ExpenseFormNotifier exposes 422 field validation errors', () async {
    final repo = _FakeExpenseRepository();
    repo.onCreate = (_) async {
      throw const ApiException(
        message: 'Validation failed',
        statusCode: 422,
        validationErrors: {
          'label': ['Le libellé est requis.'],
        },
      );
    };

    final container = ProviderContainer(
      overrides: [expenseRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final result = await container.read(expenseFormProvider.notifier).create({});
    expect(result, isNull);
    final formState = container.read(expenseFormProvider);
    expect(formState.firstFieldError('label'), 'Le libellé est requis.');
  });

  test('ExpenseActionNotifier cancels expense', () async {
    final repo = _FakeExpenseRepository();
    repo.onCancel = (id, reason) async =>
        _sampleExpense(id: id, status: 'cancelled');

    final container = ProviderContainer(
      overrides: [expenseRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final updated = await container
        .read(expenseActionProvider.notifier)
        .cancel(1, reason: 'Doublon');
    expect(updated?.isCancelled, isTrue);
    expect(
      container.read(expenseActionProvider).successMessage,
      'Dépense annulée avec succès.',
    );
  });
}


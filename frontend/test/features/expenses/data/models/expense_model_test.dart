import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/expenses/data/models/expense_model.dart';

void main() {
  group('ExpenseAmountFormatter', () {
    test('normalizes valid positive amounts with comma or spaces', () {
      expect(ExpenseAmountFormatter.normalizeInput('150'), '150');
      expect(ExpenseAmountFormatter.normalizeInput(' 150,50 '), '150.50');
      expect(ExpenseAmountFormatter.normalizeInput('1 250.5'), '1250.5');
    });

    test('rejects zero, negative, non-numeric, or >2 decimals', () {
      expect(ExpenseAmountFormatter.normalizeInput('0'), isNull);
      expect(ExpenseAmountFormatter.normalizeInput('0.00'), isNull);
      expect(ExpenseAmountFormatter.normalizeInput('-10'), isNull);
      expect(ExpenseAmountFormatter.normalizeInput('12.345'), isNull);
      expect(ExpenseAmountFormatter.normalizeInput('abc'), isNull);
    });

    test('validateInput returns French error messages', () {
      expect(ExpenseAmountFormatter.validateInput(''), isNotNull);
      expect(ExpenseAmountFormatter.validateInput('0'), isNotNull);
      expect(ExpenseAmountFormatter.validateInput('12.345'), isNotNull);
      expect(ExpenseAmountFormatter.validateInput('250.75'), isNull);
    });

    test('formatDisplay formats USD with 2 decimals and CDF without .00', () {
      expect(
        ExpenseAmountFormatter.formatDisplay('1500.50', currencyCode: 'USD'),
        '1\u00A0500,50 USD',
      );
      expect(
        ExpenseAmountFormatter.formatDisplay('245000.00', currencyCode: 'CDF'),
        '245\u00A0000 CDF',
      );
      expect(
        ExpenseAmountFormatter.formatDisplay('245000.50', currencyCode: 'CDF'),
        '245\u00A0000,50 CDF',
      );
    });
  });

  group('ExpenseModel & ExpensePage', () {
    final sampleJson = {
      'id': 12,
      'reference': 'EXP-202612-000012',
      'label': 'Facture électricité SNEL',
      'category_id': 2,
      'category': {'id': 2, 'name': 'Eau et électricité', 'slug': 'utilities'},
      'event_id': 4,
      'event': {'id': 4, 'title': 'Veillée de Noël', 'status': 'planned'},
      'currency_id': 1,
      'currency': {
        'id': 1,
        'code': 'USD',
        'name': 'Dollar américain',
        'symbol': r'$',
      },
      'amount': '125.50',
      'spent_at': '2026-12-01T10:30:00+00:00',
      'payment_method': 'cash',
      'description': 'Paiement compteur principal',
      'receipt_path': null,
      'recorded_by': 1,
      'recorded_by_user': {'id': 1, 'name': 'Trésorier'},
      'status': 'active',
      'cancelled_at': null,
      'cancelled_by': null,
      'cancelled_by_user': null,
      'cancellation_reason': null,
      'created_at': '2026-12-01T10:31:00+00:00',
      'updated_at': '2026-12-01T10:31:00+00:00',
    };

    test('parses ExpenseModel from API JSON', () {
      final expense = ExpenseModel.fromJson(sampleJson);
      expect(expense.id, 12);
      expect(expense.reference, 'EXP-202612-000012');
      expect(expense.label, 'Facture électricité SNEL');
      expect(expense.categoryName, 'Eau et électricité');
      expect(expense.event?.title, 'Veillée de Noël');
      expect(expense.currencyCode, 'USD');
      expect(expense.formattedAmount, '125,50 USD');
      expect(expense.paymentMethodLabel, 'Espèces');
      expect(expense.isActive, isTrue);
      expect(expense.canBeModified, isTrue);
      expect(expense.canBeCancelled, isTrue);
      expect(expense.recordedByUser?.name, 'Trésorier');
    });

    test('parses ExpensePage from paginated JSON', () {
      final page = ExpensePage.fromJson({
        'data': [sampleJson],
        'meta': {
          'current_page': 1,
          'last_page': 2,
          'per_page': 15,
          'total': 18,
        },
      });
      expect(page.expenses, hasLength(1));
      expect(page.hasNextPage, isTrue);
      expect(page.total, 18);
    });

    test('ExpenseListParams builds query parameters cleanly', () {
      const params = ExpenseListParams(
        search: 'SNEL',
        status: 'active',
        categoryId: 2,
        currencyCode: 'USD',
        startDate: '2026-12-01',
        endDate: '2026-12-31',
      );
      expect(params.hasActiveFilters, isTrue);
      final qp = params.toQueryParameters();
      expect(qp['search'], 'SNEL');
      expect(qp['status'], 'active');
      expect(qp['category_id'], 2);
      expect(qp['currency_code'], 'USD');
      expect(qp['start_date'], '2026-12-01');
      expect(qp['end_date'], '2026-12-31');
    });
  });
}


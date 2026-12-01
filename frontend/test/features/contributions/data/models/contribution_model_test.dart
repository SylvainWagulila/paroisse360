import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/contributions/data/models/contribution_model.dart';

void main() {
  group('ContributionAmountFormatter', () {
    test('normalise la saisie utilisateur sans perte de précision', () {
      expect(ContributionAmountFormatter.normalizeInput('150'), '150');
      expect(ContributionAmountFormatter.normalizeInput(' 1 500,50 '), '1500.50');
      expect(
        ContributionAmountFormatter.normalizeInput('9999999999999.99'),
        '9999999999999.99',
      );
      expect(ContributionAmountFormatter.normalizeInput('0.50'), '0.50');
    });

    test('rejette les montants nuls, négatifs ou mal formés', () {
      expect(ContributionAmountFormatter.normalizeInput(''), isNull);
      expect(ContributionAmountFormatter.normalizeInput('0'), isNull);
      expect(ContributionAmountFormatter.normalizeInput('0.00'), isNull);
      expect(ContributionAmountFormatter.normalizeInput('-50'), isNull);
      expect(ContributionAmountFormatter.normalizeInput('12.345'), isNull);
      expect(ContributionAmountFormatter.normalizeInput('abc'), isNull);
    });

    test('retourne des messages de validation en français', () {
      expect(
        ContributionAmountFormatter.validateInput(''),
        'Le montant est requis.',
      );
      expect(
        ContributionAmountFormatter.validateInput('0'),
        'Le montant doit être strictement supérieur à 0.',
      );
      expect(
        ContributionAmountFormatter.validateInput('12.345'),
        contains('Montant invalide'),
      );
      expect(ContributionAmountFormatter.validateInput('125,50'), isNull);
    });

    test('formate USD et CDF séparément sans arithmétique flottante', () {
      expect(
        ContributionAmountFormatter.formatDisplay('1500.00', currencyCode: 'USD'),
        '1\u00A0500,00 USD',
      );
      expect(
        ContributionAmountFormatter.formatDisplay('1500.50', currencyCode: 'USD'),
        '1\u00A0500,50 USD',
      );
      expect(
        ContributionAmountFormatter.formatDisplay('245000.00', currencyCode: 'CDF'),
        '245\u00A0000 CDF',
      );
      expect(
        ContributionAmountFormatter.formatDisplay('245000.50', currencyCode: 'CDF'),
        '245\u00A0000,50 CDF',
      );
      expect(
        ContributionAmountFormatter.formatDisplay(
          '9999999999999.99',
          currencyCode: 'USD',
        ),
        '9\u00A0999\u00A0999\u00A0999\u00A0999,99 USD',
      );
    });
  });

  group('ContributionModel.fromJson', () {
    test('parse une contribution complète avec relations', () {
      final json = <String, dynamic>{
        'id': 12,
        'reference': 'CON-202612-000012',
        'member_id': 2,
        'member': {
          'id': 2,
          'member_number': 'MEM-000002',
          'full_name': 'Kabila Marie',
          'status': 'active',
        },
        'category_id': 1,
        'category': {
          'id': 1,
          'name': 'Dîme',
          'slug': 'tithe',
        },
        'event_id': 4,
        'event': {
          'id': 4,
          'title': 'Culte de Noël',
          'status': 'planned',
        },
        'currency_id': 1,
        'currency': {
          'id': 1,
          'code': 'USD',
          'name': 'Dollar américain',
          'symbol': r'$',
        },
        'amount': '250.50',
        'contributed_at': '2026-12-01T09:30:00Z',
        'payment_method': 'mobile_money',
        'notes': 'Dîme mensuelle',
        'recorded_by': 7,
        'recorded_by_user': {'id': 7, 'name': 'Trésorier'},
        'status': 'active',
      };

      final model = ContributionModel.fromJson(json);

      expect(model.id, 12);
      expect(model.reference, 'CON-202612-000012');
      expect(model.amount, '250.50');
      expect(model.formattedAmount, '250,50 USD');
      expect(model.categoryName, 'Dîme');
      expect(model.memberDisplayName, 'Kabila Marie');
      expect(model.isAnonymous, isFalse);
      expect(model.event?.title, 'Culte de Noël');
      expect(model.paymentMethodLabel, 'Mobile Money');
      expect(model.recordedByUser?.name, 'Trésorier');
      expect(model.isActive, isTrue);
      expect(model.canBeModified, isTrue);
      expect(model.canBeCancelled, isTrue);
    });

    test('parse une contribution anonyme et annulée', () {
      final json = <String, dynamic>{
        'id': 15,
        'reference': 'CON-202612-000015',
        'member_id': null,
        'member': null,
        'category_id': 2,
        'category': {'id': 2, 'name': 'Offrande ordinaire', 'slug': 'ordinary_offering'},
        'event_id': null,
        'event': null,
        'currency_id': 2,
        'currency': {'id': 2, 'code': 'CDF', 'name': 'Franc congolais', 'symbol': 'FC'},
        'amount': '50000.00',
        'contributed_at': '2026-12-01T10:00:00Z',
        'payment_method': 'cash',
        'status': 'cancelled',
        'cancelled_at': '2026-12-01T11:00:00Z',
        'cancelled_by': 1,
        'cancelled_by_user': {'id': 1, 'name': 'Admin'},
        'cancellation_reason': 'Double saisie',
      };

      final model = ContributionModel.fromJson(json);

      expect(model.isAnonymous, isTrue);
      expect(model.memberDisplayName, 'Contribution anonyme');
      expect(model.formattedAmount, '50\u00A0000 CDF');
      expect(model.isCancelled, isTrue);
      expect(model.canBeModified, isFalse);
      expect(model.canBeCancelled, isFalse);
      expect(model.cancellationReason, 'Double saisie');
      expect(model.cancelledByUser?.name, 'Admin');
    });

    test('lève FormatException si des champs obligatoires manquent', () {
      expect(
        () => ContributionModel.fromJson({'id': 1}),
        throwsFormatException,
      );
    });
  });

  group('ContributionListParams & ContributionPage', () {
    test('construit les queryParameters uniquement avec les filtres actifs', () {
      const params = ContributionListParams(
        search: 'CON-2026',
        categoryId: 1,
        currencyCode: 'USD',
        paymentMethod: 'cash',
        status: 'active',
        startDate: '2026-12-01',
        endDate: '2026-12-31',
        page: 2,
      );

      expect(params.hasActiveFilters, isTrue);
      expect(params.toQueryParameters(), {
        'page': 2,
        'per_page': 15,
        'sort_by': 'contributed_at',
        'sort_order': 'desc',
        'search': 'CON-2026',
        'category_id': 1,
        'payment_method': 'cash',
        'currency_code': 'USD',
        'status': 'active',
        'start_date': '2026-12-01',
        'end_date': '2026-12-31',
      });
    });

    test('parse une page paginée Laravel', () {
      final page = ContributionPage.fromJson({
        'data': [
          {
            'id': 1,
            'reference': 'CON-202612-000001',
            'category_id': 1,
            'currency_id': 1,
            'amount': '100.00',
            'contributed_at': '2026-12-01T08:00:00Z',
            'payment_method': 'cash',
            'status': 'active',
          },
        ],
        'meta': {
          'current_page': 1,
          'last_page': 3,
          'per_page': 15,
          'total': 35,
        },
      });

      expect(page.contributions, hasLength(1));
      expect(page.hasNextPage, isTrue);
      expect(page.total, 35);
    });
  });
}


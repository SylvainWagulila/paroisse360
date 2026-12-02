import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/dashboard/data/models/dashboard_model.dart';

void main() {
  group('DashboardAmountFormatter', () {
    test('formate USD avec deux décimales et séparateur de milliers', () {
      expect(
        DashboardAmountFormatter.format('1500.50', currencyCode: 'USD'),
        '1\u00A0500,50 USD',
      );
      expect(
        DashboardAmountFormatter.format('-250.00', currencyCode: 'USD'),
        '-250,00 USD',
      );
    });

    test('formate CDF sans décimales superflues lorsque nulles', () {
      expect(
        DashboardAmountFormatter.format('500000.00', currencyCode: 'CDF'),
        '500\u00A0000 CDF',
      );
      expect(
        DashboardAmountFormatter.format('1250.75', currencyCode: 'CDF'),
        '1\u00A0250,75 CDF',
      );
    });

    test('formate les variations signées', () {
      expect(
        DashboardAmountFormatter.formatSignedChange('100.00', currencyCode: 'USD'),
        '+100,00 USD',
      );
      expect(
        DashboardAmountFormatter.formatSignedChange('-50.00', currencyCode: 'USD'),
        '-50,00 USD',
      );
      expect(
        DashboardAmountFormatter.formatSignedChange('0.00', currencyCode: 'USD'),
        '0 USD',
      );
    });
  });

  group('DashboardFilterParams', () {
    test('génère les paramètres de requête et groupBy recommandés', () {
      const monthParams = DashboardFilterParams(
        periodKey: DashboardPeriodKey.currentMonth,
      );
      expect(monthParams.recommendedGroupBy, DashboardGroupBy.day);
      expect(monthParams.toQueryParameters(), {'period': 'current_month'});

      const yearParams = DashboardFilterParams(
        periodKey: DashboardPeriodKey.currentYear,
      );
      expect(yearParams.recommendedGroupBy, DashboardGroupBy.month);
      expect(
        yearParams.toQueryParameters(groupBy: DashboardGroupBy.month),
        {'period': 'current_year', 'group_by': 'month'},
      );

      final customShort = DashboardFilterParams(
        periodKey: DashboardPeriodKey.custom,
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 15),
        currencyCode: 'usd',
      );
      expect(customShort.recommendedGroupBy, DashboardGroupBy.day);
      expect(customShort.toQueryParameters(), {
        'period': 'custom',
        'start_date': '2026-11-01',
        'end_date': '2026-11-15',
        'currency_code': 'USD',
      });
    });
  });

  group('Dashboard JSON parsing', () {
    test('parse /dashboard/summary complet avec USD et CDF séparés', () {
      final model = DashboardSummaryModel.fromJson({
        'period': {
          'key': 'current_month',
          'start': '2026-12-01T00:00:00+00:00',
          'end': '2026-12-31T23:59:59+00:00',
          'previous': {
            'start': '2026-11-01T00:00:00+00:00',
            'end': '2026-11-30T23:59:59+00:00',
          },
          'timezone': 'UTC',
        },
        'access': {
          'members': true,
          'events': true,
          'contributions': true,
          'expenses': true,
        },
        'members': {
          'total': 250,
          'active': 230,
          'archived': 20,
          'new_in_period': 6,
        },
        'events': {
          'upcoming': 4,
          'in_period': 12,
          'by_status': {
            'planned': 5,
            'in_progress': 2,
            'finished': 4,
            'cancelled': 1,
          },
        },
        'finances': {
          'comparison_period': {
            'start': '2026-11-01T00:00:00+00:00',
            'end': '2026-11-30T23:59:59+00:00',
          },
          'currencies': [
            {
              'currency': {
                'code': 'CDF',
                'name': 'Franc congolais',
                'symbol': 'FC',
                'decimal_places': 2,
              },
              'has_data': true,
              'previous': {
                'contributions': {'total': '400000.00', 'count': 8},
                'expenses': {'total': '120000.00', 'count': 3},
                'balance': '280000.00',
              },
              'change': {
                'contributions': '100000.00',
                'expenses': '30000.00',
                'balance': '70000.00',
              },
              'contributions': {
                'total': '500000.00',
                'count': 9,
                'by_category': [
                  {
                    'category_id': 1,
                    'name': 'Dîme',
                    'slug': 'tithe',
                    'total': '300000.00',
                    'count': 6,
                  },
                ],
              },
              'expenses': {
                'total': '150000.00',
                'count': 3,
                'by_category': [
                  {
                    'category_id': 1,
                    'name': 'Opérations',
                    'slug': 'operations',
                    'total': '150000.00',
                    'count': 3,
                  },
                ],
              },
              'balance': '350000.00',
            },
          ],
        },
      });

      expect(model.members?.total, 250);
      expect(model.members?.newInPeriod, 6);
      expect(model.events?.upcoming, 4);
      expect(model.finances?.currencies.length, 1);
      final cdf = model.finances!.currencies.first;
      expect(cdf.currency.code, 'CDF');
      expect(cdf.balance, '350000.00');
      expect(cdf.contributions?.byCategory.first.name, 'Dîme');
    });

    test('parse /dashboard/charts et /dashboard/upcoming-events', () {
      final charts = DashboardChartsModel.fromJson({
        'period': {
          'key': 'current_year',
          'start': '2026-01-01T00:00:00+00:00',
          'end': '2026-12-31T23:59:59+00:00',
          'timezone': 'UTC',
        },
        'group_by': 'month',
        'access': {
          'members': true,
          'events': true,
          'contributions': true,
          'expenses': true,
        },
        'has_data': true,
        'currencies': [
          {
            'currency': {'code': 'USD', 'name': 'Dollar américain', 'symbol': r'$'},
            'has_data': true,
            'contributions': [
              {'period': '2026-01', 'amount': '0.00', 'count': 0},
              {'period': '2026-02', 'amount': '1200.00', 'count': 12},
            ],
            'expenses': [
              {'period': '2026-01', 'amount': '0.00', 'count': 0},
              {'period': '2026-02', 'amount': '450.00', 'count': 3},
            ],
          },
        ],
      });

      expect(charts.hasData, isTrue);
      expect(charts.currencies.first.contributions.length, 2);
      expect(charts.currencies.first.contributions[1].plotValue, 1200.0);

      final upcoming = DashboardUpcomingEventsModel.fromJson({
        'events': [
          {
            'id': 8,
            'title': 'Culte dominical',
            'starts_at': '2026-12-06T09:00:00Z',
            'status': 'planned',
          },
        ],
      });
      expect(upcoming.events.length, 1);
      expect(upcoming.events.first.title, 'Culte dominical');
    });
  });
}


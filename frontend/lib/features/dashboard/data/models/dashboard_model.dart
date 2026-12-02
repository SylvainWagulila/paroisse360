import 'package:flutter/foundation.dart';

import '../../../contributions/data/models/contribution_model.dart';
import '../../../events/data/models/event_model.dart';
import '../../../expenses/data/models/expense_model.dart';

/// Clés de période supportées par l'API Dashboard Phase 9B.
abstract final class DashboardPeriodKey {
  static const String currentMonth = 'current_month';
  static const String previousMonth = 'previous_month';
  static const String currentYear = 'current_year';
  static const String custom = 'custom';

  static const List<String> all = [
    currentMonth,
    previousMonth,
    currentYear,
    custom,
  ];

  static String labelOf(String key) {
    return switch (key) {
      currentMonth => 'Ce mois',
      previousMonth => 'Mois préc.',
      currentYear => 'Cette année',
      custom => 'Personnalisé',
      _ => key,
    };
  }
}

/// Regroupement temporel des séries de graphiques.
abstract final class DashboardGroupBy {
  static const String day = 'day';
  static const String month = 'month';
  static const String year = 'year';
}

/// Paramètres de requête pour `/dashboard/summary` et `/dashboard/charts`.
@immutable
class DashboardFilterParams {
  const DashboardFilterParams({
    this.periodKey = DashboardPeriodKey.currentMonth,
    this.startDate,
    this.endDate,
    this.currencyCode,
  });

  final String periodKey;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? currencyCode;

  String get recommendedGroupBy {
    if (periodKey == DashboardPeriodKey.currentYear) {
      return DashboardGroupBy.month;
    }
    if (periodKey == DashboardPeriodKey.custom &&
        startDate != null &&
        endDate != null) {
      if (endDate!.difference(startDate!).inDays > 35) {
        return DashboardGroupBy.month;
      }
    }
    return DashboardGroupBy.day;
  }

  Map<String, dynamic> toQueryParameters({String? groupBy}) {
    final map = <String, dynamic>{
      'period': periodKey,
    };
    if (periodKey == DashboardPeriodKey.custom &&
        startDate != null &&
        endDate != null) {
      map['start_date'] = _formatYmd(startDate!);
      map['end_date'] = _formatYmd(endDate!);
    }
    if (currencyCode != null && currencyCode!.trim().isNotEmpty) {
      map['currency_code'] = currencyCode!.trim().toUpperCase();
    }
    if (groupBy != null && groupBy.isNotEmpty) {
      map['group_by'] = groupBy;
    }
    return map;
  }

  DashboardFilterParams copyWith({
    String? periodKey,
    DateTime? startDate,
    DateTime? endDate,
    String? currencyCode,
    bool clearDates = false,
    bool clearCurrency = false,
  }) {
    return DashboardFilterParams(
      periodKey: periodKey ?? this.periodKey,
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
      currencyCode:
          clearCurrency ? null : (currencyCode ?? this.currencyCode),
    );
  }

  static String _formatYmd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  bool operator ==(Object other) {
    return other is DashboardFilterParams &&
        other.periodKey == periodKey &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.currencyCode == currencyCode;
  }

  @override
  int get hashCode =>
      Object.hash(periodKey, startDate, endDate, currencyCode);
}

/// Formatage sans arithmétique flottante des montants décimaux retournés par l'API.
abstract final class DashboardAmountFormatter {
  static String format(String rawAmount, {required String currencyCode}) {
    final trimmed = rawAmount.trim();
    if (trimmed.isEmpty) {
      return '0,00 $currencyCode';
    }

    final isNegative = trimmed.startsWith('-');
    final unsigned = isNegative ? trimmed.substring(1) : trimmed;
    final parts = unsigned.split('.');
    final intPart = parts[0].isEmpty ? '0' : parts[0];
    final decPart = parts.length > 1
        ? parts[1].padRight(2, '0').substring(0, 2)
        : '00';

    final groupedInt = _groupThousands(intPart);
    final sign = isNegative ? '-' : '';

    if (currencyCode.toUpperCase() == 'CDF' && decPart == '00') {
      return '$sign$groupedInt $currencyCode';
    }
    return '$sign$groupedInt,$decPart $currencyCode';
  }

  static String formatSignedChange(
    String rawAmount, {
    required String currencyCode,
  }) {
    final trimmed = rawAmount.trim();
    if (trimmed.isEmpty || trimmed == '0' || trimmed == '0.00') {
      return '0 $currencyCode';
    }
    final formatted = format(trimmed, currencyCode: currencyCode);
    if (trimmed.startsWith('-')) {
      return formatted;
    }
    return '+$formatted';
  }

  static String _groupThousands(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('\u00A0');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

/// Droits d'accès effectifs retournés par le backend Dashboard.
@immutable
class DashboardAccess {
  const DashboardAccess({
    required this.members,
    required this.events,
    required this.contributions,
    required this.expenses,
  });

  final bool members;
  final bool events;
  final bool contributions;
  final bool expenses;

  bool get hasFinances => contributions || expenses;

  factory DashboardAccess.fromJson(Map<String, dynamic> json) {
    return DashboardAccess(
      members: json['members'] == true,
      events: json['events'] == true,
      contributions: json['contributions'] == true,
      expenses: json['expenses'] == true,
    );
  }
}

/// Métadonnées de la période retournée par le backend.
@immutable
class DashboardPeriodInfo {
  const DashboardPeriodInfo({
    required this.key,
    required this.start,
    required this.end,
    this.previousStart,
    this.previousEnd,
    this.timezone = 'UTC',
  });

  final String key;
  final String start;
  final String end;
  final String? previousStart;
  final String? previousEnd;
  final String timezone;

  factory DashboardPeriodInfo.fromJson(Map<String, dynamic> json) {
    final prev = json['previous'];
    return DashboardPeriodInfo(
      key: json['key'] as String? ?? DashboardPeriodKey.currentMonth,
      start: json['start'] as String? ?? '',
      end: json['end'] as String? ?? '',
      previousStart: prev is Map ? prev['start'] as String? : null,
      previousEnd: prev is Map ? prev['end'] as String? : null,
      timezone: json['timezone'] as String? ?? 'UTC',
    );
  }
}

/// Indicateurs membres (`GET /dashboard/summary`).
@immutable
class DashboardMembersSummary {
  const DashboardMembersSummary({
    required this.total,
    required this.active,
    required this.archived,
    required this.newInPeriod,
  });

  final int total;
  final int active;
  final int archived;
  final int newInPeriod;

  factory DashboardMembersSummary.fromJson(Map<String, dynamic> json) {
    return DashboardMembersSummary(
      total: (json['total'] as num?)?.toInt() ?? 0,
      active: (json['active'] as num?)?.toInt() ?? 0,
      archived: (json['archived'] as num?)?.toInt() ?? 0,
      newInPeriod: (json['new_in_period'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Indicateurs événements (`GET /dashboard/summary`).
@immutable
class DashboardEventsSummary {
  const DashboardEventsSummary({
    required this.upcoming,
    required this.inPeriod,
    required this.planned,
    required this.inProgress,
    required this.finished,
    required this.cancelled,
  });

  final int upcoming;
  final int inPeriod;
  final int planned;
  final int inProgress;
  final int finished;
  final int cancelled;

  factory DashboardEventsSummary.fromJson(Map<String, dynamic> json) {
    final byStatus = json['by_status'];
    final map = byStatus is Map ? Map<String, dynamic>.from(byStatus) : const <String, dynamic>{};
    return DashboardEventsSummary(
      upcoming: (json['upcoming'] as num?)?.toInt() ?? 0,
      inPeriod: (json['in_period'] as num?)?.toInt() ?? 0,
      planned: (map['planned'] as num?)?.toInt() ?? 0,
      inProgress: (map['in_progress'] as num?)?.toInt() ?? 0,
      finished: (map['finished'] as num?)?.toInt() ?? 0,
      cancelled: (map['cancelled'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Devise retournée dans les agrégats Dashboard.
@immutable
class DashboardCurrencyInfo {
  const DashboardCurrencyInfo({
    required this.code,
    required this.name,
    this.symbol,
    this.decimalPlaces = 2,
  });

  final String code;
  final String name;
  final String? symbol;
  final int decimalPlaces;

  factory DashboardCurrencyInfo.fromJson(Map<String, dynamic> json) {
    return DashboardCurrencyInfo(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      symbol: json['symbol'] as String?,
      decimalPlaces: (json['decimal_places'] as num?)?.toInt() ?? 2,
    );
  }
}

/// Répartition financière par catégorie.
@immutable
class DashboardCategoryBreakdown {
  const DashboardCategoryBreakdown({
    required this.categoryId,
    required this.name,
    required this.slug,
    required this.total,
    required this.count,
  });

  final int categoryId;
  final String name;
  final String slug;
  final String total;
  final int count;

  factory DashboardCategoryBreakdown.fromJson(Map<String, dynamic> json) {
    return DashboardCategoryBreakdown(
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      total: _asDecimalString(json['total']),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Agrégat courant (contributions ou dépenses) pour une devise.
@immutable
class DashboardFinancialBucket {
  const DashboardFinancialBucket({
    required this.total,
    required this.count,
    required this.byCategory,
  });

  final String total;
  final int count;
  final List<DashboardCategoryBreakdown> byCategory;

  factory DashboardFinancialBucket.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['by_category'];
    final categories = <DashboardCategoryBreakdown>[];
    if (rawCategories is List) {
      for (final item in rawCategories) {
        if (item is Map) {
          categories.add(
            DashboardCategoryBreakdown.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }
    return DashboardFinancialBucket(
      total: _asDecimalString(json['total']),
      count: (json['count'] as num?)?.toInt() ?? 0,
      byCategory: List.unmodifiable(categories),
    );
  }
}

/// Agrégat de comparaison sur la période précédente.
@immutable
class DashboardPreviousFinancialBucket {
  const DashboardPreviousFinancialBucket({
    required this.total,
    required this.count,
  });

  final String total;
  final int count;

  factory DashboardPreviousFinancialBucket.fromJson(Map<String, dynamic> json) {
    return DashboardPreviousFinancialBucket(
      total: _asDecimalString(json['total']),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Synthèse financière pour une devise donnée (sans mélange de devises).
@immutable
class DashboardCurrencySummary {
  const DashboardCurrencySummary({
    required this.currency,
    required this.hasData,
    this.contributions,
    this.expenses,
    this.balance,
    this.previousContributions,
    this.previousExpenses,
    this.previousBalance,
    this.changeContributions,
    this.changeExpenses,
    this.changeBalance,
  });

  final DashboardCurrencyInfo currency;
  final bool hasData;
  final DashboardFinancialBucket? contributions;
  final DashboardFinancialBucket? expenses;
  final String? balance;
  final DashboardPreviousFinancialBucket? previousContributions;
  final DashboardPreviousFinancialBucket? previousExpenses;
  final String? previousBalance;
  final String? changeContributions;
  final String? changeExpenses;
  final String? changeBalance;

  factory DashboardCurrencySummary.fromJson(Map<String, dynamic> json) {
    final currencyJson = json['currency'];
    if (currencyJson is! Map) {
      throw const FormatException('Devise manquante dans le résumé.');
    }

    final prevJson = json['previous'] is Map
        ? Map<String, dynamic>.from(json['previous'] as Map)
        : const <String, dynamic>{};
    final changeJson = json['change'] is Map
        ? Map<String, dynamic>.from(json['change'] as Map)
        : const <String, dynamic>{};

    return DashboardCurrencySummary(
      currency: DashboardCurrencyInfo.fromJson(
        Map<String, dynamic>.from(currencyJson),
      ),
      hasData: json['has_data'] == true,
      contributions: json['contributions'] is Map
          ? DashboardFinancialBucket.fromJson(
              Map<String, dynamic>.from(json['contributions'] as Map),
            )
          : null,
      expenses: json['expenses'] is Map
          ? DashboardFinancialBucket.fromJson(
              Map<String, dynamic>.from(json['expenses'] as Map),
            )
          : null,
      balance: json['balance'] != null ? _asDecimalString(json['balance']) : null,
      previousContributions: prevJson['contributions'] is Map
          ? DashboardPreviousFinancialBucket.fromJson(
              Map<String, dynamic>.from(prevJson['contributions'] as Map),
            )
          : null,
      previousExpenses: prevJson['expenses'] is Map
          ? DashboardPreviousFinancialBucket.fromJson(
              Map<String, dynamic>.from(prevJson['expenses'] as Map),
            )
          : null,
      previousBalance: prevJson['balance'] != null
          ? _asDecimalString(prevJson['balance'])
          : null,
      changeContributions: changeJson['contributions'] != null
          ? _asDecimalString(changeJson['contributions'])
          : null,
      changeExpenses: changeJson['expenses'] != null
          ? _asDecimalString(changeJson['expenses'])
          : null,
      changeBalance: changeJson['balance'] != null
          ? _asDecimalString(changeJson['balance'])
          : null,
    );
  }
}

/// Section `finances` de `GET /dashboard/summary`.
@immutable
class DashboardFinancesSummary {
  const DashboardFinancesSummary({
    this.comparisonStart,
    this.comparisonEnd,
    required this.currencies,
  });

  final String? comparisonStart;
  final String? comparisonEnd;
  final List<DashboardCurrencySummary> currencies;

  factory DashboardFinancesSummary.fromJson(Map<String, dynamic> json) {
    final comp = json['comparison_period'];
    final rawCurrencies = json['currencies'];
    final list = <DashboardCurrencySummary>[];
    if (rawCurrencies is List) {
      for (final item in rawCurrencies) {
        if (item is Map) {
          list.add(
            DashboardCurrencySummary.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    return DashboardFinancesSummary(
      comparisonStart: comp is Map ? comp['start'] as String? : null,
      comparisonEnd: comp is Map ? comp['end'] as String? : null,
      currencies: List.unmodifiable(list),
    );
  }
}

/// Réponse complète de `GET /dashboard/summary`.
@immutable
class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.period,
    required this.access,
    this.members,
    this.events,
    this.finances,
  });

  final DashboardPeriodInfo period;
  final DashboardAccess access;
  final DashboardMembersSummary? members;
  final DashboardEventsSummary? events;
  final DashboardFinancesSummary? finances;

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final periodJson = json['period'];
    final accessJson = json['access'];
    if (periodJson is! Map || accessJson is! Map) {
      throw const FormatException('Réponse /dashboard/summary invalide.');
    }

    return DashboardSummaryModel(
      period: DashboardPeriodInfo.fromJson(
        Map<String, dynamic>.from(periodJson),
      ),
      access: DashboardAccess.fromJson(
        Map<String, dynamic>.from(accessJson),
      ),
      members: json['members'] is Map
          ? DashboardMembersSummary.fromJson(
              Map<String, dynamic>.from(json['members'] as Map),
            )
          : null,
      events: json['events'] is Map
          ? DashboardEventsSummary.fromJson(
              Map<String, dynamic>.from(json['events'] as Map),
            )
          : null,
      finances: json['finances'] is Map
          ? DashboardFinancesSummary.fromJson(
              Map<String, dynamic>.from(json['finances'] as Map),
            )
          : null,
    );
  }
}

/// Point d'une série temporelle (`GET /dashboard/charts`).
@immutable
class DashboardChartPoint {
  const DashboardChartPoint({
    required this.period,
    required this.amount,
    required this.count,
  });

  final String period;
  final String amount;
  final int count;

  /// Valeur numérique utilisée uniquement pour le tracé graphique `fl_chart`.
  double get plotValue => double.tryParse(amount) ?? 0.0;

  factory DashboardChartPoint.fromJson(Map<String, dynamic> json) {
    return DashboardChartPoint(
      period: json['period'] as String? ?? '',
      amount: _asDecimalString(json['amount']),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Séries temporelles pour une devise donnée.
@immutable
class DashboardCurrencyChart {
  const DashboardCurrencyChart({
    required this.currency,
    required this.hasData,
    this.contributions = const [],
    this.expenses = const [],
  });

  final DashboardCurrencyInfo currency;
  final bool hasData;
  final List<DashboardChartPoint> contributions;
  final List<DashboardChartPoint> expenses;

  factory DashboardCurrencyChart.fromJson(Map<String, dynamic> json) {
    final currencyJson = json['currency'];
    if (currencyJson is! Map) {
      throw const FormatException('Devise manquante dans les graphiques.');
    }
    return DashboardCurrencyChart(
      currency: DashboardCurrencyInfo.fromJson(
        Map<String, dynamic>.from(currencyJson),
      ),
      hasData: json['has_data'] == true,
      contributions: _parsePoints(json['contributions']),
      expenses: _parsePoints(json['expenses']),
    );
  }

  static List<DashboardChartPoint> _parsePoints(dynamic raw) {
    if (raw is! List) return const [];
    final list = <DashboardChartPoint>[];
    for (final item in raw) {
      if (item is Map) {
        list.add(
          DashboardChartPoint.fromJson(Map<String, dynamic>.from(item)),
        );
      }
    }
    return List.unmodifiable(list);
  }
}

/// Réponse complète de `GET /dashboard/charts`.
@immutable
class DashboardChartsModel {
  const DashboardChartsModel({
    required this.period,
    required this.groupBy,
    required this.access,
    required this.currencies,
    required this.hasData,
  });

  final DashboardPeriodInfo period;
  final String groupBy;
  final DashboardAccess access;
  final List<DashboardCurrencyChart> currencies;
  final bool hasData;

  factory DashboardChartsModel.fromJson(Map<String, dynamic> json) {
    final periodJson = json['period'];
    final accessJson = json['access'];
    if (periodJson is! Map || accessJson is! Map) {
      throw const FormatException('Réponse /dashboard/charts invalide.');
    }

    final rawCurrencies = json['currencies'];
    final list = <DashboardCurrencyChart>[];
    if (rawCurrencies is List) {
      for (final item in rawCurrencies) {
        if (item is Map) {
          list.add(
            DashboardCurrencyChart.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return DashboardChartsModel(
      period: DashboardPeriodInfo.fromJson(
        Map<String, dynamic>.from(periodJson),
      ),
      groupBy: json['group_by'] as String? ?? DashboardGroupBy.month,
      access: DashboardAccess.fromJson(
        Map<String, dynamic>.from(accessJson),
      ),
      currencies: List.unmodifiable(list),
      hasData: json['has_data'] == true,
    );
  }
}

/// Réponse complète de `GET /dashboard/recent-activities`.
@immutable
class DashboardRecentActivitiesModel {
  const DashboardRecentActivitiesModel({
    required this.canViewContributions,
    required this.canViewExpenses,
    this.contributions = const [],
    this.expenses = const [],
  });

  final bool canViewContributions;
  final bool canViewExpenses;
  final List<ContributionModel> contributions;
  final List<ExpenseModel> expenses;

  bool get isEmpty => contributions.isEmpty && expenses.isEmpty;

  factory DashboardRecentActivitiesModel.fromJson(Map<String, dynamic> json) {
    final accessJson = json['access'];
    final accessMap = accessJson is Map
        ? Map<String, dynamic>.from(accessJson)
        : const <String, dynamic>{};

    final contributions = <ContributionModel>[];
    if (json['contributions'] is List) {
      for (final item in json['contributions'] as List) {
        if (item is Map) {
          contributions.add(
            ContributionModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final expenses = <ExpenseModel>[];
    if (json['expenses'] is List) {
      for (final item in json['expenses'] as List) {
        if (item is Map) {
          expenses.add(
            ExpenseModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return DashboardRecentActivitiesModel(
      canViewContributions: accessMap['contributions'] == true,
      canViewExpenses: accessMap['expenses'] == true,
      contributions: List.unmodifiable(contributions),
      expenses: List.unmodifiable(expenses),
    );
  }
}

/// Réponse complète de `GET /dashboard/upcoming-events`.
@immutable
class DashboardUpcomingEventsModel {
  const DashboardUpcomingEventsModel({required this.events});

  final List<EventModel> events;

  factory DashboardUpcomingEventsModel.fromJson(Map<String, dynamic> json) {
    final raw = json['events'];
    final events = <EventModel>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          events.add(EventModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return DashboardUpcomingEventsModel(events: List.unmodifiable(events));
  }
}

String _asDecimalString(dynamic value) {
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  if (value is num) {
    return value.toStringAsFixed(2);
  }
  return '0.00';
}


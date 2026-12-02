import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/dashboard_remote_data_source.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../state/dashboard_state.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

final dashboardRemoteDataSourceProvider = Provider<DashboardRemoteDataSource>((
  ref,
) {
  return DashboardRemoteDataSource(ref.watch(dioProvider));
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(ref.watch(dashboardRemoteDataSourceProvider));
});

// ─── Notifier principal ──────────────────────────────────────────────────────

class DashboardNotifier extends Notifier<DashboardState> {
  bool _disposed = false;

  @override
  DashboardState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
    });
    Future.microtask(load);
    return const DashboardState.initial();
  }

  /// Charge toutes les sections autorisées du Dashboard pour la période active.
  Future<void> load({bool isRefresh = false}) async {
    if (_disposed) return;

    final user = ref.read(authControllerProvider).user;
    if (user == null) {
      state = state.copyWith(isLoading: false, isRefreshing: false);
      return;
    }

    state = state.copyWith(
      isLoading: !isRefresh && state.summary == null,
      isRefreshing: isRefresh,
      isForbidden: false,
      clearError: true,
      clearChartsError: true,
      clearRecentActivitiesError: true,
      clearUpcomingEventsError: true,
    );

    final repo = ref.read(dashboardRepositoryProvider);
    final params = state.params;

    final canViewFinances = user.hasPermission('contributions.view') ||
        user.hasPermission('expenses.view');
    final canViewEvents = user.hasPermission('events.view');

    DashboardSummaryModel? summary;
    String? summaryError;
    var forbidden = false;

    DashboardChartsModel? charts;
    String? chartsError;

    DashboardRecentActivitiesModel? recentActivities;
    String? recentActivitiesError;

    DashboardUpcomingEventsModel? upcomingEvents;
    String? upcomingEventsError;

    await Future.wait([
      () async {
        try {
          summary = await repo.summary(params);
        } on ApiException catch (e) {
          if (e.statusCode == 403) {
            forbidden = true;
          } else {
            summaryError = e.message;
          }
        } catch (_) {
          summaryError = 'Impossible de charger le tableau de bord.';
        }
      }(),
      if (canViewFinances)
        () async {
          try {
            charts = await repo.charts(
              params,
              groupBy: params.recommendedGroupBy,
            );
          } on ApiException catch (e) {
            if (e.statusCode != 403) {
              chartsError = e.message;
            }
          } catch (_) {
            chartsError = 'Impossible de charger les graphiques.';
          }
        }(),
      if (canViewFinances)
        () async {
          try {
            recentActivities = await repo.recentActivities(limit: 5);
          } on ApiException catch (e) {
            if (e.statusCode != 403) {
              recentActivitiesError = e.message;
            }
          } catch (_) {
            recentActivitiesError =
                'Impossible de charger les opérations récentes.';
          }
        }(),
      if (canViewEvents)
        () async {
          try {
            upcomingEvents = await repo.upcomingEvents(limit: 5);
          } on ApiException catch (e) {
            if (e.statusCode != 403) {
              upcomingEventsError = e.message;
            }
          } catch (_) {
            upcomingEventsError =
                'Impossible de charger les prochains événements.';
          }
        }(),
    ]);

    if (_disposed) return;

    if (forbidden) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        isForbidden: true,
        clearError: true,
      );
      return;
    }

    if (summary == null) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: summaryError ?? 'Impossible de charger le tableau de bord.',
      );
      return;
    }

    final resolvedCurrency = _resolveCurrencyCode(
      summary!.finances?.currencies ?? const [],
      state.selectedCurrencyCode,
    );

    state = state.copyWith(
      isLoading: false,
      isRefreshing: false,
      isForbidden: false,
      clearError: true,
      summary: summary,
      selectedCurrencyCode: resolvedCurrency,
      clearSelectedCurrency: resolvedCurrency == null,
      charts: charts,
      clearCharts: !canViewFinances,
      chartsError: chartsError,
      recentActivities: recentActivities,
      clearRecentActivities: !canViewFinances,
      recentActivitiesError: recentActivitiesError,
      upcomingEvents: upcomingEvents,
      clearUpcomingEvents: !canViewEvents,
      upcomingEventsError: upcomingEventsError,
    );
  }

  Future<void> refresh() => load(isRefresh: true);

  /// Change la période active et recharge les données.
  Future<void> selectPeriod(
    String periodKey, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (_disposed) return;
    final nextParams = state.params.copyWith(
      periodKey: periodKey,
      startDate: startDate,
      endDate: endDate,
      clearDates: periodKey != DashboardPeriodKey.custom,
    );
    if (nextParams == state.params && state.summary != null) {
      return;
    }
    state = state.copyWith(params: nextParams);
    await load(isRefresh: state.summary != null);
  }

  /// Change la devise affichée dans la synthèse financière et les graphiques.
  void selectCurrency(String currencyCode) {
    if (_disposed) return;
    if (state.selectedCurrencyCode == currencyCode) return;
    state = state.copyWith(selectedCurrencyCode: currencyCode);
  }

  String? _resolveCurrencyCode(
    List<DashboardCurrencySummary> currencies,
    String? currentCode,
  ) {
    if (currencies.isEmpty) return null;
    if (currentCode != null &&
        currencies.any((c) => c.currency.code == currentCode)) {
      return currentCode;
    }
    for (final c in currencies) {
      if (c.currency.code == 'USD') return 'USD';
    }
    return currencies.first.currency.code;
  }
}

final dashboardProvider = NotifierProvider<DashboardNotifier, DashboardState>(
  DashboardNotifier.new,
);


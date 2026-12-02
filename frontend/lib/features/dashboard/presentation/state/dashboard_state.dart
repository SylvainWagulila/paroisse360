import 'package:flutter/foundation.dart';

import '../../data/models/dashboard_model.dart';

/// État immuable du Dashboard Paroisse360 (Phase 9C).
@immutable
class DashboardState {
  const DashboardState({
    this.params = const DashboardFilterParams(),
    this.selectedCurrencyCode,
    this.isLoading = true,
    this.isRefreshing = false,
    this.isForbidden = false,
    this.error,
    this.summary,
    this.charts,
    this.chartsError,
    this.recentActivities,
    this.recentActivitiesError,
    this.upcomingEvents,
    this.upcomingEventsError,
  });

  const DashboardState.initial() : this();

  final DashboardFilterParams params;
  final String? selectedCurrencyCode;
  final bool isLoading;
  final bool isRefreshing;
  final bool isForbidden;
  final String? error;
  final DashboardSummaryModel? summary;
  final DashboardChartsModel? charts;
  final String? chartsError;
  final DashboardRecentActivitiesModel? recentActivities;
  final String? recentActivitiesError;
  final DashboardUpcomingEventsModel? upcomingEvents;
  final String? upcomingEventsError;

  /// Liste des devises disponibles dans le résumé financier.
  List<DashboardCurrencySummary> get currencySummaries =>
      summary?.finances?.currencies ?? const [];

  /// Devise actuellement sélectionnée dans le sélecteur `[USD | CDF]`.
  DashboardCurrencySummary? get activeCurrencySummary {
    final list = currencySummaries;
    if (list.isEmpty) return null;
    if (selectedCurrencyCode != null) {
      for (final item in list) {
        if (item.currency.code == selectedCurrencyCode) {
          return item;
        }
      }
    }
    return list.first;
  }

  /// Séries graphiques de la devise actuellement sélectionnée.
  DashboardCurrencyChart? get activeCurrencyChart {
    final list = charts?.currencies ?? const [];
    if (list.isEmpty) return null;
    final code = activeCurrencySummary?.currency.code ?? selectedCurrencyCode;
    if (code != null) {
      for (final item in list) {
        if (item.currency.code == code) {
          return item;
        }
      }
    }
    return list.first;
  }

  DashboardState copyWith({
    DashboardFilterParams? params,
    String? selectedCurrencyCode,
    bool clearSelectedCurrency = false,
    bool? isLoading,
    bool? isRefreshing,
    bool? isForbidden,
    String? error,
    bool clearError = false,
    DashboardSummaryModel? summary,
    DashboardChartsModel? charts,
    bool clearCharts = false,
    String? chartsError,
    bool clearChartsError = false,
    DashboardRecentActivitiesModel? recentActivities,
    bool clearRecentActivities = false,
    String? recentActivitiesError,
    bool clearRecentActivitiesError = false,
    DashboardUpcomingEventsModel? upcomingEvents,
    bool clearUpcomingEvents = false,
    String? upcomingEventsError,
    bool clearUpcomingEventsError = false,
  }) {
    return DashboardState(
      params: params ?? this.params,
      selectedCurrencyCode: clearSelectedCurrency
          ? null
          : (selectedCurrencyCode ?? this.selectedCurrencyCode),
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isForbidden: isForbidden ?? this.isForbidden,
      error: clearError ? null : (error ?? this.error),
      summary: summary ?? this.summary,
      charts: clearCharts ? null : (charts ?? this.charts),
      chartsError:
          clearChartsError ? null : (chartsError ?? this.chartsError),
      recentActivities: clearRecentActivities
          ? null
          : (recentActivities ?? this.recentActivities),
      recentActivitiesError: clearRecentActivitiesError
          ? null
          : (recentActivitiesError ?? this.recentActivitiesError),
      upcomingEvents: clearUpcomingEvents
          ? null
          : (upcomingEvents ?? this.upcomingEvents),
      upcomingEventsError: clearUpcomingEventsError
          ? null
          : (upcomingEventsError ?? this.upcomingEventsError),
    );
  }
}


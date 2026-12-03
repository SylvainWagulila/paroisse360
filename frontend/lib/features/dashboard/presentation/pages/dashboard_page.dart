import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/data/models/auth_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/dashboard_model.dart';
import '../providers/dashboard_providers.dart';
import '../state/dashboard_state.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/dashboard_sections.dart';

/// Tableau de bord principal Paroisse360 (Phase 9C).
///
/// Consomme les endpoints Phase 9B (`/dashboard/summary`, `/dashboard/charts`,
/// `/dashboard/recent-activities`, `/dashboard/upcoming-events`) dans le strict
/// respect des permissions et de la séparation des devises USD / CDF.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  static const Key logoutButtonKey = Key('dashboard_logout_button');
  static const Key logoutConfirmKey = Key('dashboard_logout_confirm');
  static const Key userNameKey = Key('dashboard_user_name');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;

    if (user == null) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    final dashState = ref.watch(dashboardProvider);
    final notifier = ref.read(dashboardProvider.notifier);

    final currencyCodes = dashState.currencySummaries
        .map((c) => c.currency.code)
        .toList(growable: false);
    final activeCurrencySummary = dashState.activeCurrencySummary;
    final activeCurrencyChart = dashState.activeCurrencyChart;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── Zone cockpit sombre ───────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      userName: user.name,
                      userInitials: user.initials,
                      roleLabel: user.roleLabels.isNotEmpty
                          ? user.roleLabels.first
                          : null,
                      isLoggingOut: authState.isLoggingOut,
                      onLogout: () => _confirmLogout(context, ref),
                      userNameKey: userNameKey,
                      logoutButtonKey: logoutButtonKey,
                    ),
                    if (!dashState.isForbidden) ...[
                      const SizedBox(height: AppDimensions.spaceMD),
                      DashboardFilterBar(
                        selectedPeriodKey: dashState.params.periodKey,
                        onSelectPeriod: (key) =>
                            _handlePeriodSelection(context, notifier, key),
                        customRangeLabel: _customRangeLabel(dashState.params),
                        currencyCodes: currencyCodes,
                        selectedCurrencyCode:
                            activeCurrencySummary?.currency.code,
                        onSelectCurrency: notifier.selectCurrency,
                      ),
                    ],
                    if (activeCurrencySummary != null &&
                        !dashState.isForbidden) ...[
                      const SizedBox(height: AppDimensions.spaceMD),
                      DashboardFinancialCockpit(
                        currencySummary: activeCurrencySummary,
                        currencyChart: activeCurrencyChart,
                        chartsError: dashState.chartsError,
                        onRetryCharts: notifier.refresh,
                      ),
                    ],
                  ],
                ),
              ),

              // ── Feuille claire flottante arrondie haut & bas ──────────────
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: AppColors.lightSheetGradient,
                    borderRadius: AppDimensions.borderRadiusSheet,
                    boxShadow: AppDimensions.floatingSheetShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: AppDimensions.borderRadiusSheet,
                    child: _buildSheetBody(
                      context,
                      ref,
                      user,
                      dashState,
                      notifier,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSheetBody(
    BuildContext context,
    WidgetRef ref,
    AuthUser user,
    DashboardState state,
    DashboardNotifier notifier,
  ) {
    if (state.isLoading && state.summary == null) {
      return const DashboardLoadingView();
    }

    if (state.isForbidden) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.space2XL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: AppDimensions.spaceMD),
              Text(
                'Tableau de bord restreint',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: AppDimensions.spaceSM),
              Text(
                'Votre compte ne dispose pas de la permission dashboard.view.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.error != null && state.summary == null) {
      return DashboardErrorView(
        message: state.error!,
        onRetry: notifier.load,
      );
    }

    final summary = state.summary;
    if (summary == null) {
      return DashboardErrorView(
        message: 'Aucune donnée disponible.',
        onRetry: notifier.load,
      );
    }

    final quickActions = _buildQuickActions(context, user);
    final activeCurrency = state.activeCurrencySummary;
    final canViewEvents = user.hasPermission('events.view');
    final canViewFinances = user.hasPermission('contributions.view') ||
        user.hasPermission('expenses.view');

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: notifier.refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.spaceLG,
          AppDimensions.spaceXL,
          AppDimensions.spaceLG,
          AppDimensions.space2XL,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (quickActions.isNotEmpty) ...[
              DashboardQuickActionsSection(actions: quickActions),
              const SizedBox(height: AppDimensions.spaceXL),
            ],
            if (summary.members != null || summary.events != null) ...[
              DashboardGeneralOverviewSection(
                members: summary.members,
                events: summary.events,
                onTapMembers: summary.members != null
                    ? () => context.go(AppRoutes.members)
                    : null,
                onTapEvents: summary.events != null
                    ? () => context.go(AppRoutes.events)
                    : null,
              ),
              const SizedBox(height: AppDimensions.spaceXL),
            ],
            if (activeCurrency != null) ...[
              DashboardFinancesSection(
                currencySummary: activeCurrency,
                onTapContributions: user.hasPermission('contributions.view')
                    ? () => context.push(AppRoutes.contributions)
                    : null,
                onTapExpenses: user.hasPermission('expenses.view')
                    ? () => context.push(AppRoutes.expenses)
                    : null,
              ),
              const SizedBox(height: AppDimensions.spaceXL),
            ],
            if (canViewEvents) ...[
              DashboardUpcomingEventsSection(
                eventsModel: state.upcomingEvents,
                error: state.upcomingEventsError,
                onTapAll: () => context.go(AppRoutes.events),
                onTapEvent: (event) =>
                    context.push(AppRoutes.eventDetail(event.id)),
                onRetry: notifier.refresh,
              ),
              const SizedBox(height: AppDimensions.spaceXL),
            ],
            if (canViewFinances) ...[
              DashboardRecentActivitiesSection(
                activities: state.recentActivities,
                error: state.recentActivitiesError,
                onTapContribution: (c) =>
                    context.push(AppRoutes.contributionDetail(c.id)),
                onTapExpense: (e) =>
                    context.push(AppRoutes.expenseDetail(e.id)),
                onRetry: notifier.refresh,
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<DashboardQuickActionItem> _buildQuickActions(
    BuildContext context,
    AuthUser user,
  ) {
    final items = <DashboardQuickActionItem>[];

    if (user.hasPermission('users.view')) {
      items.add(
        DashboardQuickActionItem(
          label: 'Utilisateurs',
          icon: Icons.manage_accounts_outlined,
          color: AppColors.secondary,
          bgColor: AppColors.infoBgSubtle,
          onTap: () => context.push(AppRoutes.users),
        ),
      );
    }

    if (user.hasPermission('members.create')) {
      items.add(
        DashboardQuickActionItem(
          label: 'Ajouter un membre',
          icon: Icons.person_add_alt_1_rounded,
          color: AppColors.info,
          bgColor: AppColors.infoBgSubtle,
          onTap: () => context.push(AppRoutes.memberCreate),
        ),
      );
    }

    if (user.hasPermission('contributions.create')) {
      items.add(
        DashboardQuickActionItem(
          label: 'Nouvelle contribution',
          icon: Icons.volunteer_activism_outlined,
          color: AppColors.success,
          bgColor: AppColors.successBgSubtle,
          onTap: () => context.push(AppRoutes.contributionCreate),
        ),
      );
    }

    if (user.hasPermission('expenses.create')) {
      items.add(
        DashboardQuickActionItem(
          label: 'Nouvelle dépense',
          icon: Icons.receipt_long_outlined,
          color: AppColors.error,
          bgColor: AppColors.errorBgSubtle,
          onTap: () => context.push(AppRoutes.expenseCreate),
        ),
      );
    }

    if (user.hasPermission('events.create')) {
      items.add(
        DashboardQuickActionItem(
          label: 'Créer une activité',
          icon: Icons.event_available_outlined,
          color: AppColors.warning,
          bgColor: AppColors.warningBgSubtle,
          onTap: () => context.push(AppRoutes.eventCreate),
        ),
      );
    }

    return items;
  }

  Future<void> _handlePeriodSelection(
    BuildContext context,
    DashboardNotifier notifier,
    String periodKey,
  ) async {
    if (periodKey != DashboardPeriodKey.custom) {
      await notifier.selectPeriod(periodKey);
      return;
    }

    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(
        start: DateTime(now.year, now.month, 1),
        end: now,
      ),
      helpText: 'Période personnalisée (max 366 jours)',
      confirmText: 'Appliquer',
      cancelText: 'Annuler',
    );

    if (range == null || !context.mounted) return;

    if (range.end.difference(range.start).inDays > 366) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La période personnalisée ne peut pas dépasser 366 jours.',
          ),
        ),
      );
      return;
    }

    await notifier.selectPeriod(
      DashboardPeriodKey.custom,
      startDate: range.start,
      endDate: range.end,
    );
  }

  String? _customRangeLabel(DashboardFilterParams params) {
    if (params.periodKey != DashboardPeriodKey.custom ||
        params.startDate == null ||
        params.endDate == null) {
      return null;
    }
    String fmt(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    return '${fmt(params.startDate!)} - ${fmt(params.endDate!)}';
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;

        return AlertDialog(
          backgroundColor: AppColors.surfaceLight,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusCard,
          ),
          title: Text(
            'Se déconnecter ?',
            style: textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
          ),
          content: Text(
            'Votre session sera fermée et vous devrez saisir vos identifiants '
            'pour accéder à nouveau à Paroisse360.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              key: logoutConfirmKey,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.textOnAccent,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Déconnexion'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

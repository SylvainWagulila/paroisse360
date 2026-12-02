import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

/// Page centrale du pôle Finances.
///
/// Regroupe l'accès aux modules financiers existants (Contributions et
/// Dépenses) en respectant les permissions de l'utilisateur connecté.
class FinancesPage extends ConsumerWidget {
  const FinancesPage({super.key});

  static const Key contributionsCardKey = Key('finances_contributions_card');
  static const Key expensesCardKey = Key('finances_expenses_card');
  static const Key reportsCardKey = Key('finances_reports_card');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final canViewContributions =
        user?.hasPermission('contributions.view') ?? false;
    final canCreateContributions =
        user?.hasPermission('contributions.create') ?? false;
    final canViewExpenses = user?.hasPermission('expenses.view') ?? false;
    final canCreateExpenses = user?.hasPermission('expenses.create') ?? false;
    final canExportReports =
        user?.hasPermission('reports.financial.export') ?? false;
    final hasAnyAccess =
        canViewContributions || canViewExpenses || canExportReports;
    final textTheme = Theme.of(context).textTheme;

    if (!hasAnyAccess) {
      return Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.space2XL),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 56,
                      color: AppColors.textOnDarkSecondary,
                    ),
                    const SizedBox(height: AppDimensions.spaceLG),
                    Text(
                      'Accès non autorisé',
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.textOnDarkPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceSM),
                    Text(
                      'Vous n\'avez pas la permission d\'accéder aux modules financiers.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textOnDarkSecondary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceXL),
                    ElevatedButton.icon(
                      onPressed: () => context.go(AppRoutes.dashboard),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Retour à l\'accueil'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── En-tête sombre ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceLG,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Finances',
                            style: textTheme.displayLarge?.copyWith(
                              fontSize: 24,
                              color: AppColors.textOnDarkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceXS),
                          Text(
                            'Gestion des recettes et sorties de caisse',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textOnDarkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Feuille flottante claire ──────────────────────────────────
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: AppColors.lightSheetGradient,
                    borderRadius: AppDimensions.borderRadiusSheet,
                    boxShadow: AppDimensions.floatingSheetShadow,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spaceXL,
                      AppDimensions.spaceXL,
                      AppDimensions.spaceXL,
                      AppDimensions.space2XL,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Modules financiers',
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spaceXS),
                        Text(
                          'Sélectionnez un module pour consulter ou enregistrer des opérations.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spaceXL),

                        if (canViewContributions)
                          _FinanceModuleCard(
                            key: contributionsCardKey,
                            icon: Icons.volunteer_activism_outlined,
                            accentColor: AppColors.success,
                            accentBg: AppColors.successBgSubtle,
                            title: 'Contributions',
                            subtitle: 'Enregistrer et suivre les dîmes, offrandes et dons',
                            onTap: () => context.push(AppRoutes.contributions),
                            quickActionLabel: canCreateContributions
                                ? 'Nouvelle contribution'
                                : null,
                            onQuickAction: canCreateContributions
                                ? () =>
                                      context.push(AppRoutes.contributionCreate)
                                : null,
                          ),

                        if (canViewContributions &&
                            (canViewExpenses || canExportReports))
                          const SizedBox(height: AppDimensions.spaceLG),

                        if (canViewExpenses)
                          _FinanceModuleCard(
                            key: expensesCardKey,
                            icon: Icons.receipt_long_outlined,
                            accentColor: AppColors.error,
                            accentBg: AppColors.errorBgSubtle,
                            title: 'Dépenses',
                            subtitle: 'Enregistrer et suivre les dépenses paroissiales',
                            onTap: () => context.push(AppRoutes.expenses),
                            quickActionLabel: canCreateExpenses
                                ? 'Nouvelle dépense'
                                : null,
                            onQuickAction: canCreateExpenses
                                ? () => context.push(AppRoutes.expenseCreate)
                                : null,
                          ),

                        if (canViewExpenses && canExportReports)
                          const SizedBox(height: AppDimensions.spaceLG),

                        if (canExportReports)
                          _FinanceModuleCard(
                            key: reportsCardKey,
                            icon: Icons.picture_as_pdf_outlined,
                            accentColor: AppColors.info,
                            accentBg: AppColors.infoBgSubtle,
                            title: 'Rapports PDF',
                            subtitle: 'Générer, ouvrir et partager les rapports financiers',
                            onTap: () => context.push(AppRoutes.reports),
                          ),
                      ],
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
}

class _FinanceModuleCard extends StatelessWidget {
  const _FinanceModuleCard({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.accentBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.quickActionLabel,
    this.onQuickAction,
  });

  final IconData icon;
  final Color accentColor;
  final Color accentBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? quickActionLabel;
  final VoidCallback? onQuickAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppDimensions.borderRadiusCard,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppDimensions.spaceLG),
          decoration: BoxDecoration(
            color: AppColors.surfaceLightCard,
            borderRadius: AppDimensions.borderRadiusCard,
            border: Border.all(color: AppColors.borderLightSubtle),
            boxShadow: AppDimensions.lightCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accentBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accentColor, size: 22),
                  ),
                  const SizedBox(width: AppDimensions.spaceMD),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                    size: 22,
                  ),
                ],
              ),
              if (quickActionLabel != null && onQuickAction != null) ...[
                const SizedBox(height: AppDimensions.spaceMD),
                const Divider(color: AppColors.dividerLight, height: 1),
                const SizedBox(height: AppDimensions.spaceMD),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onQuickAction,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spaceMD,
                        vertical: AppDimensions.spaceXS,
                      ),
                      minimumSize: const Size(0, 40),
                      backgroundColor: accentBg.withValues(alpha: 0.6),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusPill,
                      ),
                    ),
                    icon: Icon(Icons.add_rounded, size: 18, color: accentColor),
                    label: Text(
                      quickActionLabel!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

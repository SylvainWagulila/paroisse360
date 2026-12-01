import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/contribution_model.dart';

/// Utilitaires de formatage de dates et heures en français (sans dépendance externe).
abstract final class ContributionDateFormatter {
  static String formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  static String formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }

  static String formatDateTime(DateTime dt) =>
      '${formatDate(dt)} à ${formatTime(dt)}';

  static String formatApiDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }
}

/// Badge sémantique du statut d'une contribution selon `design_system.md`.
class ContributionStatusBadge extends StatelessWidget {
  const ContributionStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (fg, bg) = _colorsFor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceSM,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Text(
        ContributionStatus.labelOf(status),
        style: textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  static (Color, Color) _colorsFor(String status) {
    return switch (status) {
      ContributionStatus.active => (
        AppColors.success,
        AppColors.successBgSubtle,
      ),
      ContributionStatus.cancelled => (
        AppColors.error,
        AppColors.errorBgSubtle,
      ),
      _ => (AppColors.textSecondary, AppColors.surfaceLight),
    };
  }
}

/// Carte d'une contribution dans la liste paginée.
class ContributionListCard extends StatelessWidget {
  const ContributionListCard({
    super.key,
    required this.contribution,
    required this.onTap,
  });

  final ContributionModel contribution;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final contributedAt = contribution.contributedAtDateTime;
    final isCancelled = contribution.isCancelled;
    final flowColor = isCancelled ? AppColors.error : AppColors.success;
    final flowBg =
        isCancelled ? AppColors.errorBgSubtle : AppColors.successBgSubtle;

    return Semantics(
      button: true,
      label:
          '${contribution.categoryName}, ${contribution.formattedAmount}, ${contribution.statusLabel}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spaceLG,
            vertical: AppDimensions.spaceXS,
          ),
          padding: const EdgeInsets.all(AppDimensions.spaceLG),
          decoration: BoxDecoration(
            color: AppColors.surfaceLightCard,
            borderRadius: AppDimensions.borderRadiusCard,
            border: Border.all(
              color: isCancelled
                  ? AppColors.error.withValues(alpha: 0.35)
                  : AppColors.borderLightSubtle,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F091924),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Indicateur directionnel (recette) ────────────────────────
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: flowBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCancelled
                      ? Icons.block_rounded
                      : Icons.south_west_rounded,
                  color: flowColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppDimensions.spaceMD),
              // ── Corps principal ──────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            contribution.categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              color: isCancelled
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              decoration: isCancelled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spaceSM),
                        Text(
                          contribution.formattedAmount,
                          style: textTheme.titleMedium?.copyWith(
                            color: isCancelled
                                ? AppColors.error
                                : AppColors.success,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            decoration: isCancelled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spaceXS),
                    Row(
                      children: [
                        Icon(
                          contribution.isAnonymous
                              ? Icons.person_off_outlined
                              : Icons.person_outline_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            contribution.memberDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spaceXS),
                    Wrap(
                      spacing: AppDimensions.spaceSM,
                      runSpacing: AppDimensions.spaceXS,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          contribution.reference,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (contributedAt != null)
                          Text(
                            '• ${ContributionDateFormatter.formatDate(contributedAt)}',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        Text(
                          '• ${contribution.paymentMethodLabel}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        if (isCancelled)
                          ContributionStatusBadge(status: contribution.status),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// État vide de la liste des contributions.
class ContributionListEmpty extends StatelessWidget {
  const ContributionListEmpty({
    super.key,
    required this.hasFilters,
    this.onResetFilters,
    this.onCreateContribution,
  });

  final bool hasFilters;
  final VoidCallback? onResetFilters;
  final VoidCallback? onCreateContribution;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.space2XL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.volunteer_activism_outlined,
              size: 56,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              hasFilters
                  ? 'Aucune contribution ne correspond aux critères.'
                  : 'Aucune contribution enregistrée',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              hasFilters
                  ? 'Modifiez ou réinitialisez vos filtres pour afficher toutes les contributions.'
                  : 'Les dîmes, offrandes et dons enregistrés apparaîtront ici.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceXL),
            if (hasFilters && onResetFilters != null)
              OutlinedButton.icon(
                onPressed: onResetFilters,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Réinitialiser les filtres'),
              )
            else if (onCreateContribution != null)
              ElevatedButton.icon(
                onPressed: onCreateContribution,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Enregistrer une contribution'),
              ),
          ],
        ),
      ),
    );
  }
}

/// État d'erreur avec bouton de réessai.
class ContributionListError extends StatelessWidget {
  const ContributionListError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.space2XL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: AppColors.error,
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              'Chargement impossible',
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceXL),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pied de liste pour la pagination infinie.
class ContributionLoadMoreFooter extends StatelessWidget {
  const ContributionLoadMoreFooter({
    super.key,
    required this.isLoadingMore,
    this.error,
    required this.onRetry,
  });

  final bool isLoadingMore;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppDimensions.spaceLG),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }

    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceLG,
          vertical: AppDimensions.spaceMD,
        ),
        child: Column(
          children: [
            Text(
              error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceXS),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Charger la suite'),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}


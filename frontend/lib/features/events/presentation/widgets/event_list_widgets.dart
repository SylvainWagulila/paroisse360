import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/event_model.dart';

/// Utilitaires de formatage de dates et heures en français (sans dépendance externe).
abstract final class EventDateFormatter {
  static const List<String> _shortMonths = [
    'JAN',
    'FÉV',
    'MAR',
    'AVR',
    'MAI',
    'JUN',
    'JUL',
    'AOÛ',
    'SEP',
    'OCT',
    'NOV',
    'DÉC',
  ];

  static String shortMonth(int month) {
    if (month < 1 || month > 12) return '';
    return _shortMonths[month - 1];
  }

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

/// Badge sémantique du statut d'un événement selon `design_system.md`.
class EventStatusBadge extends StatelessWidget {
  const EventStatusBadge({super.key, required this.status});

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
        EventStatus.labelOf(status),
        style: textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  static (Color, Color) _colorsFor(String status) {
    return switch (status) {
      EventStatus.planned => (AppColors.warning, AppColors.warningBgSubtle),
      EventStatus.inProgress => (AppColors.info, AppColors.infoBgSubtle),
      EventStatus.finished => (AppColors.success, AppColors.successBgSubtle),
      EventStatus.cancelled => (AppColors.error, AppColors.errorBgSubtle),
      _ => (AppColors.textSecondary, AppColors.surfaceLight),
    };
  }
}

/// Carte d'un événement dans la liste paginée.
class EventListCard extends StatelessWidget {
  const EventListCard({
    super.key,
    required this.event,
    required this.onTap,
  });

  final EventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final startsAt = event.startsAtDateTime;
    final (accentFg, accentBg) = EventStatusBadge._colorsFor(event.status);

    return Semantics(
      button: true,
      label: '${event.title}, ${event.statusLabel}',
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
            border: Border.all(color: AppColors.borderLightSubtle),
            boxShadow: AppDimensions.lightCardShadow,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Vignette date
              Container(
                width: 50,
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spaceSM,
                ),
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      startsAt != null
                          ? startsAt.day.toString().padLeft(2, '0')
                          : '--',
                      style: textTheme.titleLarge?.copyWith(
                        color: accentFg,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      startsAt != null
                          ? EventDateFormatter.shortMonth(startsAt.month)
                          : '',
                      style: textTheme.labelSmall?.copyWith(
                        color: accentFg,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.spaceMD),
              // Infos principales
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              decoration: event.isCancelled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spaceSM),
                        EventStatusBadge(status: event.status),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spaceXS),
                    if (startsAt != null)
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            EventDateFormatter.formatDateTime(startsAt),
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    if (event.location != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.location!,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (event.type != null ||
                        event.formattedCollectionTarget != null) ...[
                      const SizedBox(height: AppDimensions.spaceSM),
                      Wrap(
                        spacing: AppDimensions.spaceSM,
                        runSpacing: AppDimensions.spaceXS,
                        children: [
                          if (event.type != null)
                            _MetaTag(
                              icon: Icons.category_outlined,
                              label: event.typeLabel,
                            ),
                          if (event.formattedCollectionTarget != null)
                            _MetaTag(
                              icon: Icons.savings_outlined,
                              label: event.formattedCollectionTarget!,
                              isAmount: true,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.spaceXS),
              const Padding(
                padding: EdgeInsets.only(top: AppDimensions.spaceMD),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({
    required this.icon,
    required this.label,
    this.isAmount = false,
  });

  final IconData icon;
  final String label;
  final bool isAmount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceSM,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(color: AppColors.borderLightSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: isAmount ? FontWeight.w700 : FontWeight.w600,
              fontFeatures: isAmount
                  ? const [FontFeature.tabularFigures()]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// État vide de la liste des événements.
class EventListEmpty extends StatelessWidget {
  const EventListEmpty({
    super.key,
    required this.hasFilters,
    this.onReset,
  });

  final bool hasFilters;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.space2XL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.surfaceLightCard,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderLightSubtle),
              ),
              child: const Icon(
                Icons.event_busy_outlined,
                size: 32,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              hasFilters
                  ? 'Aucun événement ne correspond à vos critères.'
                  : 'Aucun événement enregistré.',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              hasFilters
                  ? 'Essayez de modifier votre recherche ou vos filtres.'
                  : 'Créez un premier événement paroissial pour commencer.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (hasFilters && onReset != null) ...[
              const SizedBox(height: AppDimensions.spaceLG),
              OutlinedButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Réinitialiser les filtres'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// État d'erreur avec action de réessai.
class EventListError extends StatelessWidget {
  const EventListError({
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
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.errorBgSubtle,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 30,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              'Impossible de charger',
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
            const SizedBox(height: AppDimensions.spaceLG),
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

/// Indicateur de chargement de la page suivante.
class EventListLoadMoreIndicator extends StatelessWidget {
  const EventListLoadMoreIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppDimensions.spaceLG),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}


import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/member_model.dart';

/// Carte d'un fidèle dans la liste des membres.
class MemberListCard extends StatelessWidget {
  const MemberListCard({
    super.key,
    required this.member,
    required this.onTap,
  });

  final MemberModel member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isArchived = member.isArchived;

    return GestureDetector(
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
          children: [
            _MemberAvatar(initials: _initials(member.fullName), isArchived: isArchived),
            const SizedBox(width: AppDimensions.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          member.fullName,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isArchived)
                        Container(
                          margin: const EdgeInsets.only(left: AppDimensions.spaceSM),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.spaceSM,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.infoBgSubtle,
                            borderRadius: AppDimensions.borderRadiusPill,
                          ),
                          child: Text(
                            'Archivé',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.info,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spaceXS),
                  Text(
                    member.memberNumber,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (member.phone != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          member.phone!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.initials, required this.isArchived});

  final String initials;
  final bool isArchived;

  @override
  Widget build(BuildContext context) {
    final bg = isArchived ? AppColors.infoBgSubtle : AppColors.primary;
    final fg = isArchived ? AppColors.info : AppColors.textOnDarkPrimary;

    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Widget d'état vide pour la liste des membres.
class MemberListEmpty extends StatelessWidget {
  const MemberListEmpty({
    super.key,
    required this.isFiltered,
    required this.onReset,
  });

  final bool isFiltered;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.space2XL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFiltered
                  ? Icons.search_off_rounded
                  : Icons.people_outline_rounded,
              size: 64,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              isFiltered
                  ? 'Aucun membre trouvé'
                  : 'Aucun membre enregistré',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              isFiltered
                  ? 'Modifiez votre recherche ou réinitialisez les filtres.'
                  : 'Ajoutez un premier fidèle pour commencer.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            if (isFiltered) ...[
              const SizedBox(height: AppDimensions.spaceLG),
              OutlinedButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Réinitialiser les filtres'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusInput,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Widget d'état d'erreur.
class MemberListError extends StatelessWidget {
  const MemberListError({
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
              size: 56,
              color: AppColors.error,
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              'Chargement impossible',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnDarkPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusInput,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Indicateur de chargement de pages supplémentaires (bas de liste).
class MemberLoadMoreIndicator extends StatelessWidget {
  const MemberLoadMoreIndicator({super.key, this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        child: Text(
          error!,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.error,
              ),
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppDimensions.spaceLG),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}


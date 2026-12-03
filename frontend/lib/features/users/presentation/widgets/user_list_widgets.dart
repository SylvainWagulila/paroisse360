import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/user_model.dart';

/// Carte d'un utilisateur dans la liste d'administration.
class UserListCard extends StatelessWidget {
  const UserListCard({super.key, required this.user, required this.onTap});

  final UserModel user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
            _UserAvatar(initials: user.initials, isActive: user.isActive),
            const SizedBox(width: AppDimensions.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          user.name,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spaceSM),
                      UserStatusBadge(isActive: user.isActive),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spaceXS),
                  Text(
                    user.loginIdentifier,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  UserRoleChips(roles: user.roles, compact: true),
                ],
              ),
            ),
            const SizedBox(width: AppDimensions.spaceSM),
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
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.initials, required this.isActive});

  final String initials;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final bg = isActive ? AppColors.primary : AppColors.infoBgSubtle;
    final fg = isActive ? AppColors.textOnDarkPrimary : AppColors.info;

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

/// Badge de statut d'activation d'un compte.
class UserStatusBadge extends StatelessWidget {
  const UserStatusBadge({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.success : AppColors.error;
    final background = isActive
        ? AppColors.successBgSubtle
        : AppColors.errorBgSubtle;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceSM,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Text(
        isActive ? 'Actif' : 'Inactif',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Ensemble de pastilles de rôles.
class UserRoleChips extends StatelessWidget {
  const UserRoleChips({
    super.key,
    required this.roles,
    this.compact = false,
    this.maxVisible = 2,
  });

  final List<String> roles;
  final bool compact;
  final int maxVisible;

  @override
  Widget build(BuildContext context) {
    if (roles.isEmpty) {
      return Text(
        'Aucun rôle',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.textMuted,
          fontStyle: FontStyle.italic,
        ),
      );
    }

    final visible = roles.take(maxVisible).toList(growable: false);
    final hiddenCount = roles.length - visible.length;
    final textStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: AppColors.info,
      fontWeight: FontWeight.w700,
    );

    return Wrap(
      spacing: AppDimensions.spaceXS,
      runSpacing: AppDimensions.spaceXS,
      children: [
        for (final role in visible)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : AppDimensions.spaceSM,
              vertical: compact ? 1 : 3,
            ),
            decoration: BoxDecoration(
              color: AppColors.infoBgSubtle,
              borderRadius: AppDimensions.borderRadiusPill,
            ),
            child: Text(
              userRoleLabel(role),
              style: textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (hiddenCount > 0)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : AppDimensions.spaceSM,
              vertical: compact ? 1 : 3,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: AppDimensions.borderRadiusPill,
            ),
            child: Text(
              '+$hiddenCount',
              style: textStyle?.copyWith(color: AppColors.textSecondary),
            ),
          ),
      ],
    );
  }
}

/// État vide de la liste des utilisateurs.
class UserListEmpty extends StatelessWidget {
  const UserListEmpty({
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
                  : Icons.manage_accounts_outlined,
              size: 64,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              isFiltered
                  ? 'Aucun utilisateur trouvé'
                  : 'Aucun utilisateur enregistré',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              isFiltered
                  ? 'Modifiez votre recherche ou réinitialisez les filtres.'
                  : 'Créez un premier compte pour commencer.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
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

/// État d'erreur de la liste des utilisateurs.
class UserListError extends StatelessWidget {
  const UserListError({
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
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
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

/// Indicateur de chargement de pages supplémentaires.
class UserLoadMoreIndicator extends StatelessWidget {
  const UserLoadMoreIndicator({super.key, this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        child: Text(
          error!,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.error),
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

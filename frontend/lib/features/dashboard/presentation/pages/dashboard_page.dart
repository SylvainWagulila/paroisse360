import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';

/// Tableau de bord provisoire de la Phase 4B.
///
/// Il confirme uniquement que l'authentification réelle fonctionne : profil
/// issu de `/auth/me`, rôles, permissions et déconnexion. Aucun module métier
/// (statistiques, fidèles, finances, etc.) n'est développé ici.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  static const Key logoutButtonKey = Key('dashboard_logout_button');
  static const Key logoutConfirmKey = Key('dashboard_logout_confirm');
  static const Key userNameKey = Key('dashboard_user_name');
  static const Key rolesSectionKey = Key('dashboard_roles');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceLG,
                ),
                child: _DashboardHeader(
                  userInitials: user.initials,
                  isLoggingOut: authState.isLoggingOut,
                  onLogout: () => _confirmLogout(context, ref),
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: AppColors.lightSheetGradient,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDimensions.radiusSheet),
                    ),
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
                        const _PhasePill(),
                        const SizedBox(height: AppDimensions.spaceLG),
                        Text(
                          'Bienvenue,',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spaceXS),
                        Text(
                          user.name,
                          key: DashboardPage.userNameKey,
                          style: textTheme.displayLarge?.copyWith(
                            fontSize: 26,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spaceSM),
                        Row(
                          children: [
                            const Icon(
                              Icons.alternate_email_rounded,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppDimensions.spaceXS),
                            Expanded(
                              child: Text(
                                user.email ?? 'Email non renseigné',
                                style: textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spaceMD),
                        _AccountStatusBadge(isActive: user.isActive),
                        const SizedBox(height: AppDimensions.space2XL),
                        _SectionTitle(
                          title: 'Rôles',
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: AppDimensions.spaceMD),
                        if (user.roleLabels.isEmpty)
                          Text(
                            'Aucun rôle attribué à ce compte.',
                            style: textTheme.bodyMedium,
                          )
                        else
                          Wrap(
                            key: DashboardPage.rolesSectionKey,
                            spacing: AppDimensions.spaceSM,
                            runSpacing: AppDimensions.spaceSM,
                            children: [
                              for (final role in user.roleLabels)
                                _RoleChip(label: role),
                            ],
                          ),
                        const SizedBox(height: AppDimensions.space2XL),
                        _SectionTitle(
                          title: 'Permissions',
                          icon: Icons.verified_user_outlined,
                          trailing: '${user.permissions.length}',
                        ),
                        const SizedBox(height: AppDimensions.spaceMD),
                        if (user.permissions.isEmpty)
                          Text(
                            'Aucune permission explicite.',
                            style: textTheme.bodyMedium,
                          )
                        else
                          _PermissionsWrap(permissions: user.permissions),
                        const SizedBox(height: AppDimensions.space2XL),
                        const _SessionVerifiedCard(),
                        const SizedBox(height: AppDimensions.space2XL),
                        // ── Accès rapide modules métier ────────────────────
                        if (user.hasPermission('members.view'))
                          _ModuleAccessCard(
                            icon: Icons.people_alt_outlined,
                            title: 'Fidèles',
                            subtitle: 'Gérer les membres de la paroisse',
                            onTap: () => context.go(AppRoutes.members),
                          ),
                        if (user.hasPermission('members.view') &&
                            user.hasPermission('events.view'))
                          const SizedBox(height: AppDimensions.spaceMD),
                        if (user.hasPermission('events.view'))
                          _ModuleAccessCard(
                            icon: Icons.event_available_outlined,
                            title: 'Événements',
                            subtitle:
                                'Planifier et suivre les activités paroissiales',
                            onTap: () => context.go(AppRoutes.events),
                          ),
                        if ((user.hasPermission('members.view') ||
                                user.hasPermission('events.view')) &&
                            user.hasPermission('contributions.view'))
                          const SizedBox(height: AppDimensions.spaceMD),
                        if (user.hasPermission('contributions.view'))
                          _ModuleAccessCard(
                            icon: Icons.volunteer_activism_outlined,
                            title: 'Contributions',
                            subtitle:
                                'Enregistrer et suivre les dîmes, offrandes et dons',
                            onTap: () => context.go(AppRoutes.contributions),
                          ),
                        if ((user.hasPermission('members.view') ||
                                user.hasPermission('events.view') ||
                                user.hasPermission('contributions.view')) &&
                            user.hasPermission('expenses.view'))
                          const SizedBox(height: AppDimensions.spaceMD),
                        if (user.hasPermission('expenses.view'))
                          _ModuleAccessCard(
                            icon: Icons.receipt_long_outlined,
                            title: 'Dépenses',
                            subtitle:
                                'Enregistrer et suivre les dépenses paroissiales',
                            onTap: () => context.go(AppRoutes.expenses),
                          ),
                        const SizedBox(height: AppDimensions.space2XL),
                        _LogoutButton(
                          isLoading: authState.isLoggingOut,
                          onPressed: authState.isLoggingOut
                              ? null
                              : () => _confirmLogout(context, ref),
                        ),
                        const SizedBox(height: AppDimensions.space2XL),
                        Center(
                          child: Image.asset(
                            AppAssets.logoLight,
                            height: 24,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            opacity: const AlwaysStoppedAnimation(0.72),
                            errorBuilder: (context, error, stackTrace) {
                              return Text(
                                'Paroisse360',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              );
                            },
                          ),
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
            'pour revenir.',
            style: textTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Annuler',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              key: DashboardPage.logoutConfirmKey,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Se déconnecter',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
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

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.userInitials,
    required this.isLoggingOut,
    required this.onLogout,
  });

  final String userInitials;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        SizedBox(
          width: 142,
          height: 34,
          child: Image.asset(
            AppAssets.logo,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            filterQuality: FilterQuality.high,
            errorBuilder: (context, error, stackTrace) {
              return Text(
                'Paroisse360',
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textOnDarkPrimary,
                ),
              );
            },
          ),
        ),
        const Spacer(),
        Container(
          width: AppDimensions.avatarSize,
          height: AppDimensions.avatarSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceGlassElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.textOnDarkPrimary.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Text(
            userInitials,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.textOnDarkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spaceSM),
        IconButton(
          key: DashboardPage.logoutButtonKey,
          tooltip: 'Se déconnecter',
          onPressed: isLoggingOut ? null : onLogout,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceGlass,
            side: const BorderSide(color: AppColors.borderGlass),
            minimumSize: const Size(
              AppDimensions.minTouchTarget,
              AppDimensions.minTouchTarget,
            ),
          ),
          icon: isLoggingOut
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textOnDarkPrimary,
                  ),
                )
              : const Icon(
                  Icons.logout_rounded,
                  color: AppColors.textOnDarkPrimary,
                  size: 20,
                ),
        ),
      ],
    );
  }
}

class _PhasePill extends StatelessWidget {
  const _PhasePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceMD,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.infoBgSubtle,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(color: AppColors.info.withValues(alpha: 0.35)),
      ),
      child: Text(
        'TABLEAU DE BORD PROVISOIRE • PHASE 4B',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.info,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _AccountStatusBadge extends StatelessWidget {
  const _AccountStatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.success : AppColors.error;
    final background = isActive
        ? AppColors.successBgSubtle
        : AppColors.errorBgSubtle;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceMD,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle_outline : Icons.block_outlined,
            size: 15,
            color: color,
          ),
          const SizedBox(width: AppDimensions.spaceXS),
          Text(
            isActive ? 'Compte actif' : 'Compte désactivé',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon, this.trailing});

  final String title;
  final IconData icon;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: AppDimensions.spaceSM),
        Text(
          title,
          style: textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceSM,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLightCard,
              borderRadius: AppDimensions.borderRadiusPill,
              border: Border.all(color: AppColors.borderLightSubtle),
            ),
            child: Text(
              trailing!,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceMD,
        vertical: AppDimensions.spaceSM,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(color: AppColors.borderLightSubtle),
        boxShadow: AppDimensions.lightCardShadow,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PermissionsWrap extends StatelessWidget {
  const _PermissionsWrap({required this.permissions});

  final List<String> permissions;

  static const int _visibleCount = 8;

  @override
  Widget build(BuildContext context) {
    final visible = permissions.take(_visibleCount).toList(growable: false);
    final remaining = permissions.length - visible.length;
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      spacing: AppDimensions.spaceSM,
      runSpacing: AppDimensions.spaceSM,
      children: [
        for (final permission in visible)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceSM,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: AppColors.infoBgSubtle,
              borderRadius: AppDimensions.borderRadiusPill,
            ),
            child: Text(
              permission,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.info,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (remaining > 0)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceSM,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLightCard,
              borderRadius: AppDimensions.borderRadiusPill,
              border: Border.all(color: AppColors.borderLightSubtle),
            ),
            child: Text(
              '+$remaining autres',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _SessionVerifiedCard extends StatelessWidget {
  const _SessionVerifiedCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: BoxDecoration(
        color: AppColors.successBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: AppColors.textOnDarkPrimary,
              size: 19,
            ),
          ),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Session vérifiée',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Votre identité et vos permissions ont été confirmées par '
                  'le serveur Paroisse360.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.isLoading, required this.onPressed});

  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.errorBgSubtle,
          side: BorderSide(
            color: AppColors.error.withValues(alpha: 0.55),
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusInput,
          ),
        ),
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.error,
                ),
              )
            : const Icon(
                Icons.logout_rounded,
                size: 19,
                color: AppColors.error,
              ),
        label: Text(
          isLoading ? 'Déconnexion…' : 'Se déconnecter',
          style: textTheme.titleMedium?.copyWith(
            color: AppColors.error,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Carte d'accès rapide à un module métier.
class _ModuleAccessCard extends StatelessWidget {
  const _ModuleAccessCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        decoration: BoxDecoration(
          color: AppColors.surfaceLightCard,
          borderRadius: AppDimensions.borderRadiusCard,
          border: Border.all(color: AppColors.borderLightSubtle),
          boxShadow: AppDimensions.lightCardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.textOnDarkPrimary, size: 22),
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
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

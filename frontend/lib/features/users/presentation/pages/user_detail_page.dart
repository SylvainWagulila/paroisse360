import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/data/models/auth_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/user_model.dart';
import '../providers/user_providers.dart';
import '../widgets/user_list_widgets.dart';
import '../widgets/user_role_widgets.dart';

/// Fiche détaillée d'un compte utilisateur.
class UserDetailPage extends ConsumerWidget {
  const UserDetailPage({super.key, required this.userId});

  final int userId;

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.users);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authControllerProvider).user;
    final canView = currentUser?.hasPermission('users.view') ?? false;

    if (!canView) {
      return _ForbiddenScaffold(
        message:
            'Vous n\'avez pas la permission de consulter les utilisateurs.',
        onBack: () => context.go(AppRoutes.dashboard),
      );
    }

    final asyncUser = ref.watch(userDetailProvider(userId));

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: asyncUser.when(
            loading: () => _loadingView(context),
            error: (err, _) => _errorView(context, ref, err),
            data: (user) => _detailView(context, ref, user, currentUser),
          ),
        ),
      ),
    );
  }

  Widget _loadingView(BuildContext context) {
    return Column(
      children: [
        _AppBar(title: 'Fiche utilisateur', onBack: () => _navigateBack(context)),
        const Expanded(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      ],
    );
  }

  Widget _errorView(BuildContext context, WidgetRef ref, Object err) {
    final message = err is ApiException
        ? err.message
        : 'Chargement impossible.';
    return Column(
      children: [
        _AppBar(title: 'Fiche utilisateur', onBack: () => _navigateBack(context)),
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
            child: UserListError(
              message: message,
              onRetry: () =>
                  ref.read(userDetailProvider(userId).notifier).refresh(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailView(
    BuildContext context,
    WidgetRef ref,
    UserModel user,
    AuthUser? currentUser,
  ) {
    final canUpdate = currentUser?.hasPermission('users.update') ?? false;
    final canManageRoles =
        currentUser?.hasPermission('users.manage_roles') ?? false;
    final canChangeStatus =
        currentUser?.hasPermission('users.deactivate') ?? false;
    final isSelf = currentUser?.id == user.id;
    final actionState = ref.watch(userActionProvider);

    return Column(
      children: [
        _AppBar(
          title: 'Fiche utilisateur',
          onBack: () => _navigateBack(context),
          actions: [
            if (canUpdate)
              IconButton(
                onPressed: () => context.push(AppRoutes.userEdit(user.id)),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceGlass,
                  side: const BorderSide(color: AppColors.borderGlass),
                ),
                icon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.textOnDarkPrimary,
                  size: 18,
                ),
                tooltip: 'Modifier',
              ),
          ],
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
                  _UserHeader(user: user),
                  const SizedBox(height: AppDimensions.space2XL),

                  _SectionTitle(
                    title: 'Informations du compte',
                    icon: Icons.badge_outlined,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  _InfoRow(label: 'Nom', value: user.name),
                  _InfoRow(
                    label: 'Identifiant',
                    value: user.username ?? 'Non renseigné',
                    muted: user.username == null,
                  ),
                  _InfoRow(
                    label: 'Email',
                    value: user.email ?? 'Non renseigné',
                    muted: user.email == null,
                  ),
                  _InfoRow(
                    label: 'Téléphone',
                    value: user.phone ?? 'Non renseigné',
                    muted: user.phone == null,
                  ),
                  if (user.createdAt != null)
                    _InfoRow(
                      label: 'Créé le',
                      value: _formatDateTime(user.createdAt!),
                    ),
                  _InfoRow(
                    label: 'Dernier accès',
                    value: user.lastLoginAt != null
                        ? _formatDateTime(user.lastLoginAt!)
                        : 'Jamais connecté',
                    muted: user.lastLoginAt == null,
                  ),

                  const SizedBox(height: AppDimensions.space2XL),
                  _SectionTitle(
                    title: 'Rôles',
                    icon: Icons.admin_panel_settings_outlined,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  if (user.roles.isEmpty)
                    Text(
                      'Aucun rôle attribué.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                    )
                  else
                    UserRoleChips(roles: user.roles, maxVisible: 10),
                  const SizedBox(height: AppDimensions.spaceSM),
                  Text(
                    '${user.permissions.length} permission'
                    '${user.permissions.length != 1 ? "s" : ""} effective'
                    '${user.permissions.length != 1 ? "s" : ""}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),

                  if (canManageRoles) ...[
                    const SizedBox(height: AppDimensions.spaceLG),
                    if (isSelf)
                      _InfoBanner(
                        icon: Icons.lock_outline_rounded,
                        message:
                            'Vous ne pouvez pas modifier vos propres rôles.',
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: actionState.isLoading
                            ? null
                            : () => _openRoleSheet(context, ref, user),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusInput,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        icon: const Icon(
                          Icons.manage_accounts_outlined,
                          size: 18,
                        ),
                        label: const Text('Modifier les rôles'),
                      ),
                  ],

                  if (user.isAdministrator && user.isActive) ...[
                    const SizedBox(height: AppDimensions.spaceMD),
                    _InfoBanner(
                      icon: Icons.shield_outlined,
                      message:
                          'Le dernier administrateur actif ne peut être ni '
                          'désactivé ni privé de son rôle (règle serveur).',
                    ),
                  ],

                  const SizedBox(height: AppDimensions.space2XL),
                  _SectionTitle(
                    title: 'Statut du compte',
                    icon: Icons.toggle_on_outlined,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  _StatusCard(user: user),
                  if (canChangeStatus) ...[
                    const SizedBox(height: AppDimensions.spaceMD),
                    _StatusActionButton(
                      isActive: user.isActive,
                      isLoading: actionState.isLoading,
                      onPressed: actionState.isLoading
                          ? null
                          : () => _confirmStatusChange(
                              context,
                              ref,
                              user,
                              isSelf: isSelf,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openRoleSheet(BuildContext context, WidgetRef ref, UserModel user) {
    ref.read(userActionProvider.notifier).reset();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UserRoleEditSheet(
        user: user,
        onUpdated: (updated) {
          ref.read(userDetailProvider(user.id).notifier).update(updated);
          ref.read(userListProvider.notifier).replaceUser(updated);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Rôles mis à jour avec succès.'),
                backgroundColor: AppColors.success,
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _confirmStatusChange(
    BuildContext context,
    WidgetRef ref,
    UserModel user, {
    required bool isSelf,
  }) async {
    final targetActive = !user.isActive;
    final actionLabel = targetActive ? 'Activer' : 'Désactiver';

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
            '$actionLabel ce compte ?',
            style: textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
          ),
          content: Text(
            targetActive
                ? 'Le compte pourra à nouveau se connecter à Paroisse360.'
                : 'Le compte conservera son historique, mais il ne pourra '
                      'plus se connecter et tous ses tokens seront révoqués.'
                      '${isSelf ? "\n\nVous êtes connecté avec ce compte : "
                            "votre session sera fermée immédiatement." : ""}',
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
              style: ElevatedButton.styleFrom(
                backgroundColor: targetActive
                    ? AppColors.success
                    : AppColors.error,
                foregroundColor: AppColors.textOnAccent,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(actionLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final updated = await ref
        .read(userActionProvider.notifier)
        .updateStatus(user.id, isActive: targetActive);

    if (updated != null) {
      ref.read(userDetailProvider(user.id).notifier).update(updated);
      ref.read(userListProvider.notifier).replaceUser(updated);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.isActive
                  ? 'Compte activé avec succès.'
                  : 'Compte désactivé avec succès.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
      return;
    }

    final state = ref.read(userActionProvider);
    if (!context.mounted) return;

    final message = state.isLastAdminProtected
        ? 'Le dernier administrateur actif ne peut pas être désactivé.'
        : state.error ?? 'Opération impossible. Réessayez.';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusCard,
        ),
        title: Text(
          'Opération refusée',
          style: Theme.of(
            dialogContext,
          ).textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
        ),
        content: Text(
          message,
          style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String iso) {
    try {
      final date = DateTime.parse(iso).toLocal();
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/${date.year} '
          'à ${date.hour.toString().padLeft(2, '0')}h'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

// ─── Sous-widgets ─────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  const _AppBar({
    required this.title,
    required this.onBack,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spaceLG,
        AppDimensions.spaceMD,
        AppDimensions.spaceLG,
        AppDimensions.spaceSM,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surfaceGlass,
              side: const BorderSide(color: AppColors.borderGlass),
            ),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textOnDarkPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textOnDarkPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: user.isActive ? AppColors.primary : AppColors.infoBgSubtle,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            user.initials,
            style: textTheme.headlineSmall?.copyWith(
              color: user.isActive
                  ? AppColors.textOnDarkPrimary
                  : AppColors.info,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spaceMD),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      user.loginIdentifier,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  UserStatusBadge(isActive: user.isActive),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: AppDimensions.spaceSM),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.muted = false,
  });

  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceSM),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: muted ? AppColors.textMuted : AppColors.textPrimary,
                fontWeight: muted ? FontWeight.normal : FontWeight.w500,
                fontStyle: muted ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = user.isActive ? AppColors.success : AppColors.error;
    final background = user.isActive
        ? AppColors.successBgSubtle
        : AppColors.errorBgSubtle;

    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            user.isActive
                ? Icons.check_circle_outline_rounded
                : Icons.block_rounded,
            color: color,
            size: 22,
          ),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.isActive ? 'Compte actif' : 'Compte inactif',
                  style: textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.isActive
                      ? 'Ce compte peut se connecter à Paroisse360.'
                      : 'Ce compte ne peut plus se connecter.',
                  style: textTheme.bodySmall?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusActionButton extends StatelessWidget {
  const _StatusActionButton({
    required this.isActive,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isActive;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.error : AppColors.success;
    final background = isActive
        ? AppColors.errorBgSubtle
        : AppColors.successBgSubtle;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          side: BorderSide(color: color.withValues(alpha: 0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusInput,
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        icon: isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: color,
                ),
              )
            : Icon(
                isActive
                    ? Icons.person_off_outlined
                    : Icons.person_add_alt_1_outlined,
                color: color,
                size: 18,
              ),
        label: Text(
          isLoading
              ? 'Mise à jour…'
              : (isActive ? 'Désactiver ce compte' : 'Activer ce compte'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.infoBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.info, size: 18),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.info),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForbiddenScaffold extends StatelessWidget {
  const _ForbiddenScaffold({required this.message, required this.onBack});

  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textOnDarkSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceXL),
                  ElevatedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Retour'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

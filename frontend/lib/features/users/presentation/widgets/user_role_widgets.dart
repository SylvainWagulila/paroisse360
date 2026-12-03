import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/user_model.dart';
import '../providers/user_providers.dart';
import '../state/user_state.dart';

/// Sélecteur de rôles sous forme de pastilles.
///
/// Seuls les rôles marqués `assignable` par `GET /users/roles` sont proposés.
class UserRoleSelector extends StatelessWidget {
  const UserRoleSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final List<UserRoleOption> options;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final assignable = options
        .where((option) => option.assignable)
        .toList(growable: false);

    if (assignable.isEmpty) {
      return Text(
        'Aucun rôle ne peut être attribué par votre compte.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.error,
        ),
      );
    }

    return Wrap(
      spacing: AppDimensions.spaceSM,
      runSpacing: AppDimensions.spaceSM,
      children: [
        for (final option in assignable)
          _RoleChip(
            label: option.label,
            selected: selected.contains(option.name),
            enabled: enabled,
            onTap: () {
              final next = {...selected};
              if (next.contains(option.name)) {
                next.remove(option.name);
              } else {
                next.add(option.name);
              }
              onChanged(next);
            },
          ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceSM,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceLightCard,
          borderRadius: AppDimensions.borderRadiusPill,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.borderLightSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(
                Icons.check_rounded,
                size: 14,
                color: AppColors.textOnDarkPrimary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: selected
                    ? AppColors.textOnDarkPrimary
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Feuille de modification des rôles d'un utilisateur.
///
/// Appelle uniquement `PUT /users/{id}/roles`. Les erreurs métier
/// (`SELF_ROLE_CHANGE_FORBIDDEN`, `ROLE_NOT_ASSIGNABLE`, `LAST_ADMIN_PROTECTED`)
/// sont présentées telles que renvoyées par le backend.
class UserRoleEditSheet extends ConsumerStatefulWidget {
  const UserRoleEditSheet({
    super.key,
    required this.user,
    required this.onUpdated,
  });

  final UserModel user;
  final ValueChanged<UserModel> onUpdated;

  @override
  ConsumerState<UserRoleEditSheet> createState() => _UserRoleEditSheetState();
}

class _UserRoleEditSheetState extends ConsumerState<UserRoleEditSheet> {
  Set<String>? _selected;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(userActionProvider.notifier).reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final catalog = ref.watch(userRoleCatalogProvider);
    final actionState = ref.watch(userActionProvider);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spaceXL,
        AppDimensions.spaceLG,
        AppDimensions.spaceXL,
        MediaQuery.of(context).viewInsets.bottom + AppDimensions.space2XL,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderLightSubtle,
                borderRadius: AppDimensions.borderRadiusPill,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceLG),
          Text(
            'Modifier les rôles',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceXS),
          Text(
            widget.user.name,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceXL),
          catalog.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppDimensions.spaceXL),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
            error: (error, _) => _ErrorBanner(
              message: error is ApiException
                  ? error.message
                  : 'Impossible de charger les rôles disponibles.',
            ),
            data: (options) => _buildSelector(context, options, actionState),
          ),
          if (_localError != null) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            _ErrorBanner(message: _localError!),
          ],
          if (actionState.error != null) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            _ErrorBanner(message: actionState.error!),
          ],
          if (actionState.isLastAdminProtected) ...[
            const SizedBox(height: AppDimensions.spaceXS),
            Text(
              'Le dernier administrateur actif doit conserver son rôle.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.error),
            ),
          ],
          const SizedBox(height: AppDimensions.spaceLG),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: actionState.isLoading
                      ? null
                      : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.borderLightSubtle),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusInput,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: AppDimensions.spaceMD),
              Expanded(
                child: ElevatedButton(
                  onPressed: actionState.isLoading || _selected == null
                      ? null
                      : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnDarkPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusInput,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: actionState.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textOnDarkPrimary,
                          ),
                        )
                      : const Text('Enregistrer'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelector(
    BuildContext context,
    List<UserRoleOption> options,
    UserActionState actionState,
  ) {
    final assignableNames = options
        .where((option) => option.assignable)
        .map((option) => option.name)
        .toSet();
    final nonAssignableCurrent = widget.user.roles
        .where((role) => !assignableNames.contains(role))
        .toList(growable: false);

    _selected ??= widget.user.roles
        .where(assignableNames.contains)
        .toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (nonAssignableCurrent.isNotEmpty) ...[
          _ErrorBanner(
            message:
                'Certains rôles actuels ne peuvent pas être réattribués par '
                'votre compte : ${nonAssignableCurrent.map(userRoleLabel).join(', ')}.',
          ),
          const SizedBox(height: AppDimensions.spaceMD),
        ],
        UserRoleSelector(
          options: options,
          selected: _selected!,
          enabled: !actionState.isLoading,
          onChanged: (next) => setState(() {
            _selected = next;
            _localError = null;
          }),
        ),
        const SizedBox(height: AppDimensions.spaceSM),
        Text(
          'Les rôles sélectionnés remplacent intégralement les rôles actuels.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final selected = _selected;
    if (selected == null) return;

    if (selected.isEmpty) {
      setState(() => _localError = 'Au moins un rôle est requis.');
      return;
    }

    final updated = await ref
        .read(userActionProvider.notifier)
        .updateRoles(widget.user.id, selected.toList(growable: false)..sort());

    if (updated != null && mounted) {
      widget.onUpdated(updated);
      Navigator.of(context).pop();
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.errorBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 18,
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

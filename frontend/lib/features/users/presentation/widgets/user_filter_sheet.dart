import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/user_model.dart';

/// Panneau de filtres de la liste des utilisateurs.
///
/// Filtres réellement supportés par `GET /users` : `role` et `is_active`.
class UserFilterSheet extends StatefulWidget {
  const UserFilterSheet({
    super.key,
    required this.initialParams,
    required this.onApply,
    this.roleOptions = const [],
  });

  final UserListParams initialParams;
  final void Function(UserListParams) onApply;
  final List<UserRoleOption> roleOptions;

  @override
  State<UserFilterSheet> createState() => _UserFilterSheetState();
}

class _UserFilterSheetState extends State<UserFilterSheet> {
  late String? _role;
  late bool? _isActive;

  @override
  void initState() {
    super.initState();
    _role = widget.initialParams.role;
    _isActive = widget.initialParams.isActive;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final roleNames = <String>{
      ?_role,
      for (final option in widget.roleOptions) option.name,
    }.toList(growable: false)..sort();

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
            'Filtres',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.space2XL),

          Text(
            'Statut',
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          Wrap(
            spacing: AppDimensions.spaceSM,
            runSpacing: AppDimensions.spaceSM,
            children: [
              _FilterChip(
                label: 'Tous',
                selected: _isActive == null,
                onTap: () => setState(() => _isActive = null),
              ),
              _FilterChip(
                label: 'Actifs',
                selected: _isActive == true,
                onTap: () => setState(() => _isActive = true),
              ),
              _FilterChip(
                label: 'Inactifs',
                selected: _isActive == false,
                onTap: () => setState(() => _isActive = false),
              ),
            ],
          ),

          if (roleNames.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.space2XL),
            Text(
              'Rôle',
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Tous',
                  selected: _role == null,
                  onTap: () => setState(() => _role = null),
                ),
                for (final roleName in roleNames)
                  _FilterChip(
                    label: userRoleLabel(roleName),
                    selected: _role == roleName,
                    onTap: () => setState(() => _role = roleName),
                  ),
              ],
            ),
          ],

          const SizedBox(height: AppDimensions.space2XL),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _role = null;
                      _isActive = null;
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.borderLightSubtle),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusInput,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Réinitialiser'),
                ),
              ),
              const SizedBox(width: AppDimensions.spaceMD),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final newParams = widget.initialParams.copyWith(
                      role: _role,
                      clearRole: _role == null,
                      isActive: _isActive,
                      clearIsActive: _isActive == null,
                      page: 1,
                    );
                    widget.onApply(newParams);
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnDarkPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusInput,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Appliquer'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: selected
                ? AppColors.textOnDarkPrimary
                : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

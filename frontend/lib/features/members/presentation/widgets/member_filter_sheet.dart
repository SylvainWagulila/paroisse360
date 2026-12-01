import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/member_model.dart';

/// Panneau de filtres pour la liste des membres.
/// Affiché dans un [BottomSheet] ou un dialogue.
class MemberFilterSheet extends StatefulWidget {
  const MemberFilterSheet({
    super.key,
    required this.initialParams,
    required this.onApply,
  });

  final MemberListParams initialParams;
  final void Function(MemberListParams) onApply;

  @override
  State<MemberFilterSheet> createState() => _MemberFilterSheetState();
}

class _MemberFilterSheetState extends State<MemberFilterSheet> {
  late String _status;
  late String? _gender;

  @override
  void initState() {
    super.initState();
    _status = widget.initialParams.status;
    _gender = widget.initialParams.gender;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          // Poignée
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

          // Statut
          Text(
            'Statut',
            style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          Row(
            children: [
              _FilterChip(
                label: 'Actifs',
                selected: _status == 'active',
                onTap: () => setState(() => _status = 'active'),
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              _FilterChip(
                label: 'Archivés',
                selected: _status == 'archived',
                onTap: () => setState(() => _status = 'archived'),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.space2XL),

          // Sexe
          Text(
            'Sexe',
            style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          Row(
            children: [
              _FilterChip(
                label: 'Tous',
                selected: _gender == null,
                onTap: () => setState(() => _gender = null),
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              _FilterChip(
                label: 'Hommes',
                selected: _gender == 'male',
                onTap: () => setState(() => _gender = 'male'),
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              _FilterChip(
                label: 'Femmes',
                selected: _gender == 'female',
                onTap: () => setState(() => _gender = 'female'),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.space2XL),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _status = 'active';
                      _gender = null;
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
                      status: _status,
                      gender: _gender,
                      clearGender: _gender == null,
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
                color: selected ? AppColors.textOnDarkPrimary : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}


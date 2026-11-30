import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';

/// Bouton d'action principal iridescent du Design System Paroisse360.
///
/// Gère l'état `isLoading` et désactive immédiatement le clic pour éviter les
/// doubles soumissions.
class ParoissePrimaryButton extends StatelessWidget {
  const ParoissePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon = Icons.arrow_forward_rounded,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enabled = onPressed != null && !isLoading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.65,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.iridescentCtaGradient,
            borderRadius: AppDimensions.borderRadiusCard,
            boxShadow: AppDimensions.lightCardShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: AppDimensions.borderRadiusCard,
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                height: 54,
                width: double.infinity,
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.primary,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                icon,
                                size: 17,
                                color: AppColors.textOnDarkPrimary,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.spaceMD),
                            Text(
                              label,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

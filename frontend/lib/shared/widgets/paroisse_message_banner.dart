import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';

/// Bandeau de message contextuel (erreur, information, avertissement).
class ParoisseMessageBanner extends StatelessWidget {
  const ParoisseMessageBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.isError = false,
    this.details = const [],
  });

  final String message;
  final IconData icon;
  final bool isError;
  final List<String> details;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = isError ? AppColors.errorOnDark : AppColors.infoOnDark;
    final background = isError
        ? AppColors.error.withValues(alpha: 0.16)
        : AppColors.info.withValues(alpha: 0.18);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppDimensions.borderRadiusTooltip,
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textOnDarkPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.spaceXS),
                  for (final detail in details)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '• $detail',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textOnDarkSecondary,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

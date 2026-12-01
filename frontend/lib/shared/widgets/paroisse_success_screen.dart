import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import 'paroisse_glass_card.dart';
import 'paroisse_primary_button.dart';

/// Élément de résumé facultatif affiché sur [ParoisseSuccessScreen].
@immutable
class ParoisseSuccessDetail {
  const ParoisseSuccessDetail({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;
}

/// Arguments de navigation pour afficher [ParoisseSuccessScreen] via GoRouter.
@immutable
class ParoisseSuccessArgs {
  const ParoisseSuccessArgs({
    required this.title,
    required this.message,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    this.primaryActionIcon = Icons.arrow_forward_rounded,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.secondaryActionIcon,
    this.details = const [],
    this.icon = Icons.check_rounded,
    this.accentColor = AppColors.successOnDark,
    this.animate = true,
  });

  final String title;
  final String message;
  final String primaryActionLabel;
  final void Function(BuildContext context) onPrimaryAction;
  final IconData primaryActionIcon;
  final String? secondaryActionLabel;
  final void Function(BuildContext context)? onSecondaryAction;
  final IconData? secondaryActionIcon;
  final List<ParoisseSuccessDetail> details;
  final IconData icon;
  final Color accentColor;
  final bool animate;
}

/// Écran de succès réutilisable pour les opérations métier importantes.
///
/// Conçu sans logique spécifique à un module : il peut être utilisé directement
/// comme widget ou via la route générique `AppRoutes.success` avec
/// [ParoisseSuccessArgs].
class ParoisseSuccessScreen extends StatefulWidget {
  const ParoisseSuccessScreen({
    super.key,
    required this.title,
    required this.message,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    this.primaryActionIcon = Icons.arrow_forward_rounded,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.secondaryActionIcon,
    this.details = const [],
    this.icon = Icons.check_rounded,
    this.accentColor = AppColors.successOnDark,
    this.animate = true,
  });

  final String title;
  final String message;
  final String primaryActionLabel;
  final VoidCallback onPrimaryAction;
  final IconData primaryActionIcon;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final IconData? secondaryActionIcon;
  final List<ParoisseSuccessDetail> details;
  final IconData icon;
  final Color accentColor;
  final bool animate;

  @override
  State<ParoisseSuccessScreen> createState() => _ParoisseSuccessScreenState();
}

class _ParoisseSuccessScreenState extends State<ParoisseSuccessScreen>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _scaleAnimation;
  Animation<double>? _fadeAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 450),
      );
      _controller = controller;
      _scaleAnimation = CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutBack,
      );
      _fadeAnimation = CurvedAnimation(
        parent: controller,
        curve: Curves.easeOut,
      );
      controller.forward();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasSecondary =
        widget.secondaryActionLabel != null && widget.onSecondaryAction != null;

    Widget badge = _SuccessBadge(
      icon: widget.icon,
      accentColor: widget.accentColor,
    );

    if (widget.animate && _scaleAnimation != null && _fadeAnimation != null) {
      badge = FadeTransition(
        opacity: _fadeAnimation!,
        child: ScaleTransition(
          scale: _scaleAnimation!,
          child: badge,
        ),
      );
    }

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spaceXL,
                  vertical: AppDimensions.space2XL,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight -
                            AppDimensions.space2XL * 2)
                        .clamp(0.0, double.infinity),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          badge,
                          const SizedBox(height: AppDimensions.space2XL),
                          Semantics(
                            header: true,
                            child: Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              style: textTheme.displayLarge?.copyWith(
                                fontSize: 24,
                                color: AppColors.textOnDarkPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          Text(
                            widget.message,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyLarge?.copyWith(
                              color: AppColors.textOnDarkSecondary,
                            ),
                          ),
                          if (widget.details.isNotEmpty) ...[
                            const SizedBox(height: AppDimensions.space2XL),
                            ParoisseGlassCard(
                              padding: const EdgeInsets.all(
                                AppDimensions.spaceLG,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var i = 0;
                                      i < widget.details.length;
                                      i++) ...[
                                    if (i > 0)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: AppDimensions.spaceSM,
                                        ),
                                        child: Divider(
                                          color: AppColors.dividerDark,
                                          height: 1,
                                        ),
                                      ),
                                    _DetailRow(detail: widget.details[i]),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppDimensions.space2XL),
                          ParoissePrimaryButton(
                            label: widget.primaryActionLabel,
                            icon: widget.primaryActionIcon,
                            onPressed: widget.onPrimaryAction,
                          ),
                          if (hasSecondary) ...[
                            const SizedBox(height: AppDimensions.spaceMD),
                            SizedBox(
                              width: double.infinity,
                              height: AppDimensions.buttonHeight,
                              child: OutlinedButton.icon(
                                onPressed: widget.onSecondaryAction,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textOnDarkPrimary,
                                  side: const BorderSide(
                                    color: AppColors.borderGlass,
                                  ),
                                  backgroundColor: AppColors.surfaceGlass
                                      .withValues(alpha: 0.45),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        AppDimensions.borderRadiusCard,
                                  ),
                                ),
                                icon: Icon(
                                  widget.secondaryActionIcon ??
                                      Icons.arrow_back_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  widget.secondaryActionLabel!,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.textOnDarkPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SuccessBadge extends StatelessWidget {
  const _SuccessBadge({
    required this.icon,
    required this.accentColor,
  });

  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accentColor.withValues(alpha: 0.14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.22),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accentColor,
          ),
          child: Icon(
            icon,
            size: 34,
            color: AppColors.primaryDark,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.detail});

  final ParoisseSuccessDetail detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            detail.label,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textOnDarkSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spaceMD),
        Expanded(
          flex: 3,
          child: Text(
            detail.value,
            textAlign: TextAlign.end,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textOnDarkPrimary,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}


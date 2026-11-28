import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_dimensions.dart';

/// Carte translucide signature du cockpit Paroisse360.
///
/// Réutilisable pour les cartes KPI, les filtres actifs et les conteneurs
/// posés sur le fond sombre.
class ParoisseGlassCard extends StatelessWidget {
  const ParoisseGlassCard({
    super.key,
    required this.child,
    this.padding = AppDimensions.cardPadding,
    this.radius = AppDimensions.radiusCard,
    this.width,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: padding,
      decoration: AppDimensions.glassCardDecoration(radius: radius),
      child: child,
    );
  }
}

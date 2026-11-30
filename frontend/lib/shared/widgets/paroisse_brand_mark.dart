import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'paroisse_logo_painter.dart';

/// Verrouillage de marque Paroisse360 : tuile vectorielle, nom et signature.
///
/// Le même dessin est utilisé par le splash animé et l'écran de connexion afin
/// que la succession des deux écrans reste visuellement continue.
class ParoisseBrandMark extends StatelessWidget {
  const ParoisseBrandMark({
    super.key,
    this.tileSize = 96,
    this.showTagline = true,
    this.alignment = CrossAxisAlignment.center,
  });

  final double tileSize;
  final bool showTagline;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleSize = tileSize * 0.258;
    final taglineSize = tileSize * 0.084;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        SizedBox(
          width: tileSize,
          height: tileSize,
          child: const CustomPaint(painter: ParoisseLogoPainter()),
        ),
        SizedBox(height: tileSize * 0.19),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Paroisse',
                style: textTheme.displayLarge?.copyWith(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.9,
                  color: AppColors.textOnDarkPrimary,
                ),
              ),
              TextSpan(
                text: '360',
                style: textTheme.displayLarge?.copyWith(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.5,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ),
        if (showTagline) ...[
          SizedBox(height: tileSize * 0.06),
          Text(
            'GESTION DE PAROISSE',
            style: textTheme.labelMedium?.copyWith(
              fontSize: taglineSize,
              fontWeight: FontWeight.w500,
              letterSpacing: tileSize * 0.027,
              color: AppColors.textOnDarkSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

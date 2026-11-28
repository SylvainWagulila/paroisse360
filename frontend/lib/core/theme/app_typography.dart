import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typographie officielle Paroisse360 — Plus Jakarta Sans.
abstract final class AppTypography {
  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextTheme get textTheme {
    final base = GoogleFonts.plusJakartaSansTextTheme();

    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.6,
        color: AppColors.textOnDarkPrimary,
        fontFeatures: tabularFeatures,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.4,
        color: AppColors.textOnDarkPrimary,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.30,
        letterSpacing: -0.2,
        color: AppColors.textPrimary,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: -0.1,
        color: AppColors.textPrimary,
        fontFeatures: tabularFeatures,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        letterSpacing: 0.0,
        color: AppColors.textPrimary,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.40,
        letterSpacing: 0.0,
        color: AppColors.textSecondary,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        letterSpacing: 0.1,
        color: AppColors.textMuted,
        fontFeatures: tabularFeatures,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.25,
        letterSpacing: 0.2,
        color: AppColors.textMuted,
        fontFeatures: tabularFeatures,
      ),
    );
  }

  /// Style dédié aux montants financiers alignés en colonne ou carte KPI.
  static TextStyle financialAmount({
    required double fontSize,
    Color color = AppColors.textPrimary,
    FontWeight fontWeight = FontWeight.w700,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.2,
      letterSpacing: -0.3,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }
}

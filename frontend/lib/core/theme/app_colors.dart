import 'package:material_ui/material_ui.dart';

/// Palette officielle Paroisse360 — voir `docs/design/design_system.md`.
abstract final class AppColors {
  // Marque & Accents
  static const Color primary = Color(0xFF16354B);
  static const Color primaryLight = Color(0xFF265372);
  static const Color primaryDark = Color(0xFF0E2231);
  static const Color secondary = Color(0xFF63849C);
  static const Color accent = Color(0xFFE2B368);

  // Dégradé CTA Iridescent Signature
  static const Color ctaIridescentStart = Color(0xFFD6E0EC);
  static const Color ctaIridescentEnd = Color(0xFFE7D6EF);

  // Surfaces Sombres (Cockpit)
  static const Color background = Color(0xFF122D40);
  static const Color backgroundTop = Color(0xFF112A3B);
  static const Color backgroundGlow = Color(0xFF1E4660);
  static const Color surfaceGlass = Color(0xAD234862); // ~68% opacité
  static const Color surfaceGlassElevated = Color(0xD92B5675); // ~85%
  static const Color surfaceInputDark = Color(0xFF1C3D54);

  // Surfaces Claires (Feuille de travail flottante)
  static const Color surfaceLight = Color(0xFFDCE3EC);
  static const Color surfaceLightBottom = Color(0xFFCFD8E4);
  static const Color surfaceLightCard = Color(0xFFE8EDF4);

  // Textes sur fond sombre
  static const Color textOnDarkPrimary = Color(0xFFFFFFFF);
  static const Color textOnDarkSecondary = Color(0xFF9BB3C6);
  static const Color textOnDarkMuted = Color(0xFF6F8B9F);

  // Textes sur fond clair
  static const Color textPrimary = Color(0xFF122B3C);
  static const Color textSecondary = Color(0xFF526677);
  static const Color textMuted = Color(0xFF7E8F9F);
  static const Color textOnAccent = Color(0xFFFFFFFF);

  // Bordures & Séparateurs
  static const Color borderGlass = Color(0x24FFFFFF);
  static const Color borderLightSubtle = Color(0xFFC2CDD9);
  static const Color borderFocus = Color(0xFF4A8DB7);
  static const Color dividerDark = Color(0x26FFFFFF);
  static const Color dividerLight = Color(0xFFCBD5E1);

  // Sémantique Métier Paroisse360
  static const Color success = Color(0xFF2E9E66);
  static const Color successOnDark = Color(0xFF4CD08D);
  static const Color successBgSubtle = Color(0xFFD6EFE2);

  static const Color error = Color(0xFFD9534F);
  static const Color errorOnDark = Color(0xFFF07167);
  static const Color errorBgSubtle = Color(0xFFF9DFDD);

  static const Color warning = Color(0xFFD4943A);
  static const Color warningOnDark = Color(0xFFE8B86B);
  static const Color warningBgSubtle = Color(0xFFF9EEDB);

  static const Color info = Color(0xFF2B709E);
  static const Color infoOnDark = Color(0xFF63B3ED);
  static const Color infoBgSubtle = Color(0xFFD9EAF7);

  // Dégradés prêts à l'emploi
  static const LinearGradient screenBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [backgroundTop, backgroundGlow, background],
    stops: [0.0, 0.45, 1.0],
  );

  static const LinearGradient lightSheetGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [surfaceLight, surfaceLightBottom],
  );

  static const LinearGradient iridescentCtaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [ctaIridescentStart, ctaIridescentEnd],
  );
}

@immutable
class ParoisseSemanticColors extends ThemeExtension<ParoisseSemanticColors> {
  final Color income;
  final Color incomeBg;
  final Color expense;
  final Color expenseBg;
  final Color pending;
  final Color pendingBg;
  final Color archived;
  final Color archivedBg;
  final Color glassSurface;
  final Color glassBorder;
  final Color lightSheetSurface;

  const ParoisseSemanticColors({
    required this.income,
    required this.incomeBg,
    required this.expense,
    required this.expenseBg,
    required this.pending,
    required this.pendingBg,
    required this.archived,
    required this.archivedBg,
    required this.glassSurface,
    required this.glassBorder,
    required this.lightSheetSurface,
  });

  static const ParoisseSemanticColors standard = ParoisseSemanticColors(
    income: AppColors.success,
    incomeBg: AppColors.successBgSubtle,
    expense: AppColors.error,
    expenseBg: AppColors.errorBgSubtle,
    pending: AppColors.warning,
    pendingBg: AppColors.warningBgSubtle,
    archived: AppColors.info,
    archivedBg: AppColors.infoBgSubtle,
    glassSurface: AppColors.surfaceGlass,
    glassBorder: AppColors.borderGlass,
    lightSheetSurface: AppColors.surfaceLight,
  );

  @override
  ParoisseSemanticColors copyWith({
    Color? income,
    Color? incomeBg,
    Color? expense,
    Color? expenseBg,
    Color? pending,
    Color? pendingBg,
    Color? archived,
    Color? archivedBg,
    Color? glassSurface,
    Color? glassBorder,
    Color? lightSheetSurface,
  }) {
    return ParoisseSemanticColors(
      income: income ?? this.income,
      incomeBg: incomeBg ?? this.incomeBg,
      expense: expense ?? this.expense,
      expenseBg: expenseBg ?? this.expenseBg,
      pending: pending ?? this.pending,
      pendingBg: pendingBg ?? this.pendingBg,
      archived: archived ?? this.archived,
      archivedBg: archivedBg ?? this.archivedBg,
      glassSurface: glassSurface ?? this.glassSurface,
      glassBorder: glassBorder ?? this.glassBorder,
      lightSheetSurface: lightSheetSurface ?? this.lightSheetSurface,
    );
  }

  @override
  ParoisseSemanticColors lerp(
    ThemeExtension<ParoisseSemanticColors>? other,
    double t,
  ) {
    if (other is! ParoisseSemanticColors) {
      return this;
    }

    return ParoisseSemanticColors(
      income: Color.lerp(income, other.income, t)!,
      incomeBg: Color.lerp(incomeBg, other.incomeBg, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseBg: Color.lerp(expenseBg, other.expenseBg, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      pendingBg: Color.lerp(pendingBg, other.pendingBg, t)!,
      archived: Color.lerp(archived, other.archived, t)!,
      archivedBg: Color.lerp(archivedBg, other.archivedBg, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      lightSheetSurface: Color.lerp(
        lightSheetSurface,
        other.lightSheetSurface,
        t,
      )!,
    );
  }
}

import 'package:material_ui/material_ui.dart';

/// Espacements, rayons, ombres et zones tactiles officiels.
abstract final class AppDimensions {
  // Espacements (Grille 4dp / 8dp)
  static const double spaceXS = 4.0;
  static const double spaceSM = 8.0;
  static const double spaceMD = 12.0;
  static const double spaceLG = 16.0;
  static const double spaceXL = 20.0;
  static const double space2XL = 24.0;

  // Padding Standards
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 16.0);
  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);
  static const EdgeInsets sheetPadding = EdgeInsets.all(20.0);

  // Zones Tactiles & Hauteurs Fixes
  static const double minTouchTarget = 48.0;
  static const double buttonHeight = 52.0;
  static const double inputHeight = 52.0;
  static const double bottomNavHeight = 64.0;
  static const double avatarSize = 40.0;

  // Rayons d'arrondi
  static const double radiusTooltip = 12.0;
  static const double radiusInput = 16.0;
  static const double radiusCard = 22.0;
  static const double radiusSheet = 28.0;
  static const double radiusPill = 999.0;

  static final BorderRadius borderRadiusTooltip = BorderRadius.circular(
    radiusTooltip,
  );
  static final BorderRadius borderRadiusInput = BorderRadius.circular(
    radiusInput,
  );
  static final BorderRadius borderRadiusCard = BorderRadius.circular(radiusCard);
  static final BorderRadius borderRadiusSheet = BorderRadius.circular(
    radiusSheet,
  );
  static final BorderRadius borderRadiusPill = BorderRadius.circular(radiusPill);

  // Ombres & Contours
  static const List<BoxShadow> floatingSheetShadow = [
    BoxShadow(
      color: Color(0x33081824),
      blurRadius: 24.0,
      spreadRadius: -4.0,
      offset: Offset(0, 12),
    ),
  ];

  static const List<BoxShadow> lightCardShadow = [
    BoxShadow(
      color: Color(0x140E2231),
      blurRadius: 12.0,
      spreadRadius: 0.0,
      offset: Offset(0, 4),
    ),
  ];

  static BoxDecoration glassCardDecoration({double radius = radiusCard}) {
    return BoxDecoration(
      color: const Color(0xAD234862),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0x24FFFFFF), width: 1.0),
    );
  }
}

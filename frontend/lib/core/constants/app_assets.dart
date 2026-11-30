/// Assets de marque Paroisse360 (déclarés dans `pubspec.yaml`).
abstract final class AppAssets {
  static const String brandingPath = 'assets/branding';

  /// Logo complet destiné aux fonds sombres (texte clair).
  static const String logo = '$brandingPath/logo.png';

  /// Logo complet destiné aux fonds clairs (texte bleu pétrole).
  static const String logoLight = '$brandingPath/logo_light.png';

  /// Icône carrée utilisée pour le splash natif et le lanceur Android.
  static const String logoIcon = '$brandingPath/logo_icon.png';
}

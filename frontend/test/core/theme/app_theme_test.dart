import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/theme/app_colors.dart';
import 'package:paroisse360/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('le thème respecte les fondations du Design System', () {
    final theme = AppTheme.lightTheme;

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.useMaterial3, isTrue);
    expect(theme.extension<ParoisseSemanticColors>(), isNotNull);
    expect(
      theme.textTheme.displayLarge?.fontFeatures,
      contains(FontFeature.tabularFigures()),
    );
  });
}

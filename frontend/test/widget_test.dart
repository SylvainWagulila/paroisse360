import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/app/pages/foundation_page.dart';

void main() {
  testWidgets('la page de socle affiche l\'identité de l\'application', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const FoundationPage(),
      ),
    );

    expect(find.text('Paroisse360'), findsOneWidget);
    expect(find.text('Socle technique initialisé'), findsOneWidget);
    expect(find.text('Configuration active'), findsOneWidget);
  });
}

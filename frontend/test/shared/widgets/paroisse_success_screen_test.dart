import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/shared/widgets/paroisse_success_screen.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('ParoisseSuccessScreen', () {
    testWidgets('affiche le titre, le message et le bouton principal', (
      tester,
    ) async {
      var primaryTapped = false;

      await tester.pumpWidget(
        wrap(
          ParoisseSuccessScreen(
            title: 'Événement créé avec succès !',
            message: 'Votre événement a été enregistré.',
            primaryActionLabel: 'Voir l\'événement',
            onPrimaryAction: () => primaryTapped = true,
            animate: false,
          ),
        ),
      );

      expect(find.text('Événement créé avec succès !'), findsOneWidget);
      expect(find.text('Votre événement a été enregistré.'), findsOneWidget);
      expect(find.text('Voir l\'événement'), findsOneWidget);

      await tester.tap(find.text('Voir l\'événement'));
      await tester.pump();
      expect(primaryTapped, isTrue);
    });

    testWidgets('affiche les détails facultatifs et le bouton secondaire', (
      tester,
    ) async {
      var secondaryTapped = false;

      await tester.pumpWidget(
        wrap(
          ParoisseSuccessScreen(
            title: 'Modifications enregistrées !',
            message: 'Les informations ont été mises à jour.',
            details: const [
              ParoisseSuccessDetail(label: 'Titre', value: 'Retraite Avent'),
              ParoisseSuccessDetail(label: 'Statut', value: 'Planifié'),
            ],
            primaryActionLabel: 'Voir l\'événement',
            onPrimaryAction: () {},
            secondaryActionLabel: 'Retour aux événements',
            onSecondaryAction: () => secondaryTapped = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Titre'), findsOneWidget);
      expect(find.text('Retraite Avent'), findsOneWidget);
      expect(find.text('Statut'), findsOneWidget);
      expect(find.text('Planifié'), findsOneWidget);
      expect(find.text('Retour aux événements'), findsOneWidget);

      await tester.tap(find.text('Retour aux événements'));
      await tester.pump();
      expect(secondaryTapped, isTrue);
    });

    testWidgets('n\'affiche pas de bouton secondaire si omis', (tester) async {
      await tester.pumpWidget(
        wrap(
          ParoisseSuccessScreen(
            title: 'Succès',
            message: 'Opération terminée.',
            primaryActionLabel: 'Continuer',
            onPrimaryAction: () {},
            animate: false,
          ),
        ),
      );

      expect(find.byType(OutlinedButton), findsNothing);
    });
  });
}


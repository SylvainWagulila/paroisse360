import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/dashboard/presentation/pages/dashboard_page.dart';

import '../../../../helpers/auth_test_doubles.dart';

Future<ProviderContainer> _pumpDashboard(
  WidgetTester tester, {
  required FakeAuthRepository repository,
}) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(
        () => FixedAuthController(AuthState.authenticated(testUser)),
      ),
      authRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const DashboardPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

void main() {
  testWidgets('affiche le profil et les rôles issus de /auth/me', (
    tester,
  ) async {
    await _pumpDashboard(tester, repository: FakeAuthRepository());

    expect(find.byKey(DashboardPage.userNameKey), findsOneWidget);
    expect(find.text('Marie Kabila'), findsOneWidget);
    expect(find.text('marie@paroisse.cd'), findsOneWidget);
    expect(find.text('Administrateur de la paroisse'), findsOneWidget);
    expect(find.text('Trésorier'), findsOneWidget);
    expect(find.text('Compte actif'), findsOneWidget);
    expect(find.text('Session vérifiée'), findsOneWidget);
  });

  testWidgets('demande confirmation puis déconnecte l’utilisateur', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await _pumpDashboard(tester, repository: repository);

    await tester.tap(find.byKey(DashboardPage.logoutButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Se déconnecter ?'), findsOneWidget);

    await tester.tap(find.byKey(DashboardPage.logoutConfirmKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(repository.logoutCalls, 1);
  });

  testWidgets('annuler la confirmation conserve la session', (tester) async {
    final repository = FakeAuthRepository();
    await _pumpDashboard(tester, repository: repository);

    await tester.tap(find.byKey(DashboardPage.logoutButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 0);
    expect(find.byKey(DashboardPage.userNameKey), findsOneWidget);
  });

  testWidgets('affiche l’accès rapide Fidèles uniquement avec members.view', (
    tester,
  ) async {
    await _pumpDashboard(tester, repository: FakeAuthRepository());
    expect(find.text('Fidèles'), findsOneWidget);
    expect(find.text('Gérer les membres de la paroisse'), findsOneWidget);
  });
}

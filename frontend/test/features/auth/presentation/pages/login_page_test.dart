import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/domain/exceptions/auth_failure.dart';
import 'package:paroisse360/features/auth/presentation/pages/login_page.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';

import '../../../../helpers/auth_test_doubles.dart';

Future<ProviderContainer> _pumpLogin(
  WidgetTester tester,
  FakeAuthRepository repository,
) async {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.lightTheme, home: const LoginPage()),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

Future<void> _fillCredentials(
  WidgetTester tester, {
  String email = 'marie@paroisse.cd',
  String password = 'secret',
}) async {
  await tester.enterText(find.byKey(LoginPage.emailFieldKey), email);
  await tester.enterText(find.byKey(LoginPage.passwordFieldKey), password);
}

void main() {
  testWidgets('valide les champs obligatoires', (tester) async {
    await _pumpLogin(tester, FakeAuthRepository());

    await tester.tap(find.byKey(LoginPage.submitButtonKey));
    await tester.pump();

    expect(find.text('L’email est requis.'), findsOneWidget);
    expect(find.text('Le mot de passe est requis.'), findsOneWidget);
  });

  testWidgets('rejette une adresse email invalide', (tester) async {
    await _pumpLogin(tester, FakeAuthRepository());

    await _fillCredentials(tester, email: 'pas-un-email');
    await tester.tap(find.byKey(LoginPage.submitButtonKey));
    await tester.pump();

    expect(find.text('L’adresse email est invalide.'), findsOneWidget);
  });

  testWidgets('affiche l’erreur d’identifiants invalides', (tester) async {
    final repository = FakeAuthRepository(
      loginFailure: const AuthFailure(
        type: AuthFailureType.invalidCredentials,
        message: 'Email ou mot de passe incorrect.',
      ),
    );
    final container = await _pumpLogin(tester, repository);

    await _fillCredentials(tester);
    await tester.tap(find.byKey(LoginPage.submitButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(LoginPage.errorBannerKey), findsOneWidget);
    expect(find.text('Email ou mot de passe incorrect.'), findsOneWidget);
    expect(container.read(authControllerProvider).hasLoginError, isTrue);
  });

  testWidgets('efface l’erreur dès que l’utilisateur corrige', (tester) async {
    final repository = FakeAuthRepository(
      loginFailure: const AuthFailure(
        type: AuthFailureType.invalidCredentials,
        message: 'Email ou mot de passe incorrect.',
      ),
    );
    await _pumpLogin(tester, repository);

    await _fillCredentials(tester);
    await tester.tap(find.byKey(LoginPage.submitButtonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(LoginPage.errorBannerKey), findsOneWidget);

    await tester.enterText(
      find.byKey(LoginPage.emailFieldKey),
      'marie2@paroisse.cd',
    );
    await tester.pump();

    expect(find.byKey(LoginPage.errorBannerKey), findsNothing);
  });

  testWidgets('connecte l’utilisateur avec des identifiants valides', (
    tester,
  ) async {
    final repository = FakeAuthRepository(loginResult: testSession());
    final container = await _pumpLogin(tester, repository);

    await _fillCredentials(tester);
    await tester.tap(find.byKey(LoginPage.submitButtonKey));
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);
    expect(repository.lastEmail, 'marie@paroisse.cd');
    expect(container.read(authControllerProvider).isAuthenticated, isTrue);
  });

  testWidgets('bascule la visibilité du mot de passe', (tester) async {
    await _pumpLogin(tester, FakeAuthRepository());

    EditableText passwordField() => tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(LoginPage.passwordFieldKey),
        matching: find.byType(EditableText),
      ),
    );

    expect(passwordField().obscureText, isTrue);

    await tester.tap(find.byKey(LoginPage.passwordToggleKey));
    await tester.pump();

    expect(passwordField().obscureText, isFalse);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/domain/exceptions/auth_failure.dart';
import 'package:paroisse360/features/auth/presentation/pages/session_check_page.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';

import '../../../../helpers/auth_test_doubles.dart';

Future<ProviderContainer> _pumpSessionCheck(
  WidgetTester tester,
  AuthState state, {
  FakeAuthRepository? repository,
}) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(() => FixedAuthController(state)),
      authRepositoryProvider.overrideWithValue(
        repository ?? FakeAuthRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SessionCheckPage(),
      ),
    ),
  );

  return container;
}

void main() {
  testWidgets('affiche le chargement pendant la vérification', (tester) async {
    await _pumpSessionCheck(tester, const AuthState.initializing());
    await tester.pump();

    expect(find.byKey(SessionCheckPage.loadingIndicatorKey), findsOneWidget);
    expect(find.text('Vérification de la session…'), findsOneWidget);
  });

  testWidgets('affiche une erreur réseau avec les actions de secours', (
    tester,
  ) async {
    await _pumpSessionCheck(
      tester,
      AuthState.sessionCheckFailed(
        const AuthFailure(
          type: AuthFailureType.network,
          message: 'Impossible de joindre le serveur.',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Impossible de joindre le serveur.'), findsOneWidget);
    expect(find.byKey(SessionCheckPage.retryButtonKey), findsOneWidget);
    expect(find.byKey(SessionCheckPage.logoutButtonKey), findsOneWidget);
  });

  testWidgets('le bouton de déconnexion purge la session', (tester) async {
    final repository = FakeAuthRepository(storedToken: true);
    await _pumpSessionCheck(
      tester,
      AuthState.sessionCheckFailed(
        const AuthFailure(
          type: AuthFailureType.network,
          message: 'Impossible de joindre le serveur.',
        ),
      ),
      repository: repository,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(SessionCheckPage.logoutButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(repository.logoutCalls, 1);
  });
}

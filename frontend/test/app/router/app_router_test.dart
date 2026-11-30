import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/app/router/app_router.dart';
import 'package:paroisse360/features/auth/presentation/pages/login_page.dart';
import 'package:paroisse360/features/auth/presentation/pages/session_check_page.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:paroisse360/features/splash/presentation/providers/splash_providers.dart';

import '../../helpers/auth_test_doubles.dart';

class _CompletedSplashController extends SplashCompletedController {
  @override
  bool build() => true;
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester,
  AuthState authState,
) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(() => FixedAuthController(authState)),
      splashCompletedProvider.overrideWith(_CompletedSplashController.new),
      authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
    ],
  );
  addTearDown(container.dispose);

  final router = container.read(appRouterProvider);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );

  return container;
}

void main() {
  testWidgets('un utilisateur authentifié arrive sur le tableau de bord', (
    tester,
  ) async {
    await _pumpApp(tester, AuthState.authenticated(testUser));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardPage), findsOneWidget);
    expect(find.byKey(DashboardPage.userNameKey), findsOneWidget);
  });

  testWidgets('un utilisateur non connecté arrive sur la connexion', (
    tester,
  ) async {
    await _pumpApp(tester, const AuthState.unauthenticated());
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byKey(LoginPage.emailFieldKey), findsOneWidget);
  });

  testWidgets('une session en vérification affiche l’écran de chargement', (
    tester,
  ) async {
    await _pumpApp(tester, const AuthState.initializing());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SessionCheckPage), findsOneWidget);
    expect(find.byKey(SessionCheckPage.loadingIndicatorKey), findsOneWidget);
  });
}

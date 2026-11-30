import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/app/providers/app_providers.dart';
import 'package:paroisse360/features/auth/domain/exceptions/auth_failure.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';

import '../../../../helpers/auth_test_doubles.dart';

void main() {
  late FakeAuthRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeAuthRepository();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  AuthController controller() =>
      container.read(authControllerProvider.notifier);

  AuthState state() => container.read(authControllerProvider);

  group('bootstrap', () {
    test('sans token, l’utilisateur est non connecté', () async {
      repository.storedToken = false;

      await controller().bootstrap();

      expect(state().isUnauthenticated, isTrue);
      expect(repository.meCalls, 0);
    });

    test('avec un token valide, la session est authentifiée', () async {
      repository.storedToken = true;

      await controller().bootstrap();

      expect(state().isAuthenticated, isTrue);
      expect(state().user, testUser);
      expect(repository.meCalls, 1);
    });

    test('un 401 sur /auth/me purge la session locale', () async {
      repository.storedToken = true;
      repository.meFailure = const AuthFailure(
        type: AuthFailureType.unauthorized,
        message: 'Session expirée.',
      );

      await controller().bootstrap();

      expect(state().isUnauthenticated, isTrue);
      expect(state().notice, 'Session expirée.');
      expect(repository.clearSessionCalls, 1);
    });

    test('un compte désactivé purge aussi la session locale', () async {
      repository.storedToken = true;
      repository.meFailure = const AuthFailure(
        type: AuthFailureType.accountInactive,
        message: 'Compte désactivé.',
      );

      await controller().bootstrap();

      expect(state().isUnauthenticated, isTrue);
      expect(repository.clearSessionCalls, 1);
    });

    test('une erreur réseau conserve le token et affiche une erreur', () async {
      repository.storedToken = true;
      repository.meFailure = const AuthFailure(
        type: AuthFailureType.network,
        message: 'Backend indisponible.',
      );

      await controller().bootstrap();

      expect(state().isSessionCheckFailed, isTrue);
      expect(state().failure?.isNetwork, isTrue);
      expect(repository.clearSessionCalls, 0);
    });
  });

  group('login', () {
    test('une connexion réussie authentifie l’utilisateur', () async {
      repository.loginResult = testSession();

      await controller().login(
        email: '  marie@paroisse.cd ',
        password: 'secret',
      );

      expect(state().isAuthenticated, isTrue);
      expect(state().user, testUser);
      expect(repository.lastEmail, 'marie@paroisse.cd');
      expect(repository.lastPassword, 'secret');
    });

    test(
      'des identifiants invalides exposent une erreur de connexion',
      () async {
        repository.loginFailure = const AuthFailure(
          type: AuthFailureType.invalidCredentials,
          message: 'Email ou mot de passe incorrect.',
        );

        await controller().login(email: 'marie@paroisse.cd', password: 'bad');

        expect(state().isUnauthenticated, isTrue);
        expect(state().hasLoginError, isTrue);
        expect(state().failure?.type, AuthFailureType.invalidCredentials);
      },
    );

    test('clearLoginError efface l’erreur du formulaire', () async {
      repository.loginFailure = const AuthFailure(
        type: AuthFailureType.invalidCredentials,
        message: 'Email ou mot de passe incorrect.',
      );

      await controller().login(email: 'marie@paroisse.cd', password: 'bad');
      controller().clearLoginError();

      expect(state().hasLoginError, isFalse);
    });
  });

  group('logout', () {
    test('déconnecte l’utilisateur et révoque le token', () async {
      repository.storedToken = true;
      await controller().bootstrap();

      await controller().logout();

      expect(state().isUnauthenticated, isTrue);
      expect(repository.logoutCalls, 1);
    });

    test('déconnecte localement même si le backend échoue', () async {
      repository.storedToken = true;
      await controller().bootstrap();
      repository.logoutFailure = const AuthFailure(
        type: AuthFailureType.network,
        message: 'Backend indisponible.',
      );

      await controller().logout();

      expect(state().isUnauthenticated, isTrue);
      expect(repository.logoutCalls, 1);
    });
  });

  group('expiration de session', () {
    test(
      'handleUnauthorized purge la session et notifie l’utilisateur',
      () async {
        repository.storedToken = true;
        await controller().bootstrap();

        await controller().handleUnauthorized();

        expect(state().isUnauthenticated, isTrue);
        expect(state().notice, contains('session a expiré'));
        expect(repository.clearSessionCalls, 1);
      },
    );

    test('un 401 global déclenche la déconnexion', () async {
      repository.storedToken = true;
      await controller().bootstrap();

      container.read(sessionExpiryProvider).notifyUnauthorized();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(state().isUnauthenticated, isTrue);
      expect(repository.clearSessionCalls, 1);
    });

    test('handleUnauthorized est sans effet si déjà déconnecté', () async {
      await controller().bootstrap();

      await controller().handleUnauthorized();

      expect(state().isUnauthenticated, isTrue);
      expect(repository.clearSessionCalls, 0);
    });
  });
}

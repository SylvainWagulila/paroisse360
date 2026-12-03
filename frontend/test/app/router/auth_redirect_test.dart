import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/app/router/auth_redirect.dart';
import 'package:paroisse360/core/constants/app_routes.dart';
import 'package:paroisse360/features/auth/domain/exceptions/auth_failure.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';

import '../../helpers/auth_test_doubles.dart';

void main() {
  group('resolveAuthRedirect', () {
    test('force le splash tant que son animation n’est pas terminée', () {
      const auth = AuthState.initializing();

      expect(
        resolveAuthRedirect(
          location: AppRoutes.dashboard,
          auth: auth,
          splashCompleted: false,
        ),
        AppRoutes.splash,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.splash,
          auth: auth,
          splashCompleted: false,
        ),
        isNull,
      );
    });

    test('affiche la vérification de session pendant l’initialisation', () {
      const auth = AuthState.initializing();

      expect(
        resolveAuthRedirect(
          location: AppRoutes.splash,
          auth: auth,
          splashCompleted: true,
        ),
        AppRoutes.sessionCheck,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.sessionCheck,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
    });

    test('conserve l’écran de vérification après une erreur réseau', () {
      final auth = AuthState.sessionCheckFailed(
        const AuthFailure(
          type: AuthFailureType.network,
          message: 'Backend indisponible.',
        ),
      );

      expect(
        resolveAuthRedirect(
          location: AppRoutes.login,
          auth: auth,
          splashCompleted: true,
        ),
        AppRoutes.sessionCheck,
      );
    });

    test('redirige un utilisateur authentifié vers le tableau de bord', () {
      final auth = AuthState.authenticated(testUser);

      expect(
        resolveAuthRedirect(
          location: AppRoutes.login,
          auth: auth,
          splashCompleted: true,
        ),
        AppRoutes.dashboard,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.splash,
          auth: auth,
          splashCompleted: true,
        ),
        AppRoutes.dashboard,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.dashboard,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
    });

    test('laisse un utilisateur authentifié accéder au module membres', () {
      final auth = AuthState.authenticated(testUser);

      // Sur /members, ne pas rediriger.
      expect(
        resolveAuthRedirect(
          location: AppRoutes.members,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
      // Sur /members/42, ne pas rediriger.
      expect(
        resolveAuthRedirect(
          location: '/members/42',
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
      // Sur /finances, ne pas rediriger.
      expect(
        resolveAuthRedirect(
          location: AppRoutes.finances,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
      // Sur /reports, ne pas rediriger.
      expect(
        resolveAuthRedirect(
          location: AppRoutes.reports,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
    });

    test('protège les routes d’administration des utilisateurs', () {
      final auth = AuthState.authenticated(testUser);
      const authAdmin = AuthState.unauthenticated();

      expect(
        resolveAuthRedirect(
          location: AppRoutes.users,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.userDetail(42),
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.userCreate,
          auth: authAdmin,
          splashCompleted: true,
        ),
        AppRoutes.login,
      );
    });

    test('redirige un utilisateur non connecté vers la connexion', () {
      const auth = AuthState.unauthenticated();

      expect(
        resolveAuthRedirect(
          location: AppRoutes.dashboard,
          auth: auth,
          splashCompleted: true,
        ),
        AppRoutes.login,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.login,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
    });

    test('laisse le formulaire visible pendant la connexion', () {
      const auth = AuthState.authenticating();

      expect(
        resolveAuthRedirect(
          location: AppRoutes.login,
          auth: auth,
          splashCompleted: true,
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.dashboard,
          auth: auth,
          splashCompleted: true,
        ),
        AppRoutes.login,
      );
    });
  });
}

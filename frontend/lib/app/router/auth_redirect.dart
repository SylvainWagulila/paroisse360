import '../../../core/constants/app_routes.dart';
import '../../features/auth/presentation/state/auth_state.dart';

/// Calcule la redirection de navigation en fonction de la session.
///
/// Fonction pure, sans dépendance à GoRouter ni à Riverpod, afin de pouvoir
/// être testée unitairement. Retourner `null` signifie « rester sur place ».
///
/// Règles :
/// 1. Tant que l'animation du splash n'est pas terminée, aucune autre page
///    n'est accessible.
/// 2. Pendant la vérification de la session (`/auth/me`) ou après une erreur
///    réseau, l'écran de vérification est affiché.
/// 3. Un utilisateur authentifié accède au tableau de bord protégé.
/// 4. Sinon (non connecté ou connexion en cours), l'écran de connexion est
///    affiché.
///
/// Les routes publiques sont volontairement limitées au splash et au login :
/// toute autre route est considérée comme protégée.
String? resolveAuthRedirect({
  required String location,
  required AuthState auth,
  required bool splashCompleted,
}) {
  final onSplash = location == AppRoutes.splash;
  final onLogin = location == AppRoutes.login;
  final onSessionCheck = location == AppRoutes.sessionCheck;
  final onDashboard = location == AppRoutes.dashboard;

  if (!splashCompleted) {
    return onSplash ? null : AppRoutes.splash;
  }

  if (auth.isInitializing || auth.isSessionCheckFailed) {
    return onSessionCheck ? null : AppRoutes.sessionCheck;
  }

  if (auth.isAuthenticated) {
    return onDashboard ? null : AppRoutes.dashboard;
  }

  return onLogin ? null : AppRoutes.login;
}

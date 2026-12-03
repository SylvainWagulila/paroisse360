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
/// 3. Un utilisateur authentifié accède aux routes protégées.
/// 4. Sinon (non connecté ou connexion en cours), l'écran de connexion est
///    affiché.
///
/// Routes publiques : splash, login.
/// Routes protégées : dashboard, /members, /events, /finances, /contributions,
/// /expenses, /reports, /admin/users et /success.
bool _isProtectedRoute(String location) {
  return location.startsWith(AppRoutes.dashboard) ||
      location.startsWith(AppRoutes.members) ||
      location.startsWith(AppRoutes.events) ||
      location.startsWith(AppRoutes.finances) ||
      location.startsWith(AppRoutes.contributions) ||
      location.startsWith(AppRoutes.expenses) ||
      location.startsWith(AppRoutes.reports) ||
      location.startsWith(AppRoutes.users) ||
      location == AppRoutes.success;
}

String? resolveAuthRedirect({
  required String location,
  required AuthState auth,
  required bool splashCompleted,
}) {
  final onSplash = location == AppRoutes.splash;
  final onLogin = location == AppRoutes.login;
  final onSessionCheck = location == AppRoutes.sessionCheck;
  final onProtected = _isProtectedRoute(location);

  if (!splashCompleted) {
    return onSplash ? null : AppRoutes.splash;
  }

  if (auth.isInitializing || auth.isSessionCheckFailed) {
    return onSessionCheck ? null : AppRoutes.sessionCheck;
  }

  if (auth.isAuthenticated) {
    // Si sur une route publique non protégée, aller au dashboard.
    if (!onProtected && !onSessionCheck) {
      return AppRoutes.dashboard;
    }
    return null;
  }

  return onLogin ? null : AppRoutes.login;
}

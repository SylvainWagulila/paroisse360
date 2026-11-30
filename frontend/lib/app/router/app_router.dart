import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_routes.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/session_check_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/state/auth_state.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/splash/presentation/providers/splash_providers.dart';
import 'auth_redirect.dart';

/// Router central de l'application, sensible à l'état d'authentification.
///
/// Le router attend deux signaux avant de quitter le splash :
/// - la fin de l'animation de marque (`splashCompletedProvider`) ;
/// - la résolution de la session (`authControllerProvider`).
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefreshNotifier();
  ref.onDispose(refresh.dispose);

  // Recalcule les redirections à chaque changement d'état, sans reconstruire
  // le router lui-même.
  ref.listen<AuthState>(authControllerProvider, (_, _) => refresh.refresh());
  ref.listen<bool>(splashCompletedProvider, (_, _) => refresh.refresh());

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      return resolveAuthRedirect(
        location: state.matchedLocation,
        auth: ref.read(authControllerProvider),
        splashCompleted: ref.read(splashCompletedProvider),
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.root,
        redirect: (context, state) => AppRoutes.splash,
      ),
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (context, state) => _fadePage(
          state,
          const SplashPage(),
          duration: const Duration(milliseconds: 200),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) => _fadePage(state, const LoginPage()),
      ),
      GoRoute(
        path: AppRoutes.sessionCheck,
        name: 'sessionCheck',
        pageBuilder: (context, state) => _fadePage(
          state,
          const SessionCheckPage(),
          duration: const Duration(milliseconds: 250),
        ),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        name: 'dashboard',
        pageBuilder: (context, state) =>
            _fadePage(state, const DashboardPage()),
      ),
    ],
    errorBuilder: (context, state) => _RouteErrorPage(
      message: state.error?.toString() ?? 'Page introuvable.',
    ),
  );

  ref.onDispose(router.dispose);
  return router;
});

/// Notifie GoRouter des changements de session ou de splash.
class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Transition en fondu, cohérente avec l'identité visuelle de l'application.
Page<void> _fadePage(
  GoRouterState state,
  Widget child, {
  Duration duration = const Duration(milliseconds: 350),
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(opacity: curved, child: child);
    },
  );
}

class _RouteErrorPage extends StatelessWidget {
  const _RouteErrorPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Navigation')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}

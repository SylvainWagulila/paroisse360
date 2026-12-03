import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_routes.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/session_check_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/state/auth_state.dart';
import '../../features/contributions/presentation/pages/contribution_detail_page.dart';
import '../../features/contributions/presentation/pages/contribution_form_pages.dart';
import '../../features/contributions/presentation/pages/contribution_list_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/events/presentation/pages/event_detail_page.dart';
import '../../features/events/presentation/pages/event_form_pages.dart';
import '../../features/events/presentation/pages/event_list_page.dart';
import '../../features/expenses/presentation/pages/expense_detail_page.dart';
import '../../features/expenses/presentation/pages/expense_form_pages.dart';
import '../../features/expenses/presentation/pages/expense_list_page.dart';
import '../../features/finances/presentation/pages/finances_page.dart';
import '../../features/members/presentation/pages/member_detail_page.dart';
import '../../features/members/presentation/pages/member_form_pages.dart';
import '../../features/members/presentation/pages/member_list_page.dart';
import '../../features/reports/presentation/pages/financial_report_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/splash/presentation/providers/splash_providers.dart';
import '../../features/users/presentation/pages/user_detail_page.dart';
import '../../features/users/presentation/pages/user_form_pages.dart';
import '../../features/users/presentation/pages/user_list_page.dart';
import '../../shared/widgets/paroisse_success_screen.dart';
import '../widgets/main_shell_scaffold.dart';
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
      // ── Shell principal (4 destinations persistantes) ─────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                name: 'dashboard',
                pageBuilder: (context, state) =>
                    _fadePage(state, const DashboardPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.members,
                name: 'members',
                pageBuilder: (context, state) =>
                    _fadePage(state, const MemberListPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.events,
                name: 'events',
                pageBuilder: (context, state) =>
                    _fadePage(state, const EventListPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.finances,
                name: 'finances',
                pageBuilder: (context, state) =>
                    _fadePage(state, const FinancesPage()),
              ),
            ],
          ),
        ],
      ),
      // ── Pages secondaires Membres ────────────────────────────────────────
      GoRoute(
        path: AppRoutes.memberCreate,
        name: 'memberCreate',
        pageBuilder: (context, state) =>
            _fadePage(state, const MemberCreatePage()),
      ),
      GoRoute(
        path: '/members/:id',
        name: 'memberDetail',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, MemberDetailPage(memberId: id));
        },
      ),
      GoRoute(
        path: '/members/:id/edit',
        name: 'memberEdit',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, MemberEditPage(memberId: id));
        },
      ),
      // ── Écran de succès réutilisable ──────────────────────────────────────
      GoRoute(
        path: AppRoutes.success,
        name: 'success',
        pageBuilder: (context, state) {
          final args = state.extra is ParoisseSuccessArgs
              ? state.extra! as ParoisseSuccessArgs
              : null;
          if (args == null) {
            return _fadePage(
              state,
              ParoisseSuccessScreen(
                title: 'Opération réussie',
                message: 'L\'opération a été effectuée avec succès.',
                primaryActionLabel: 'Retour au tableau de bord',
                onPrimaryAction: () => context.go(AppRoutes.dashboard),
              ),
            );
          }
          return _fadePage(
            state,
            ParoisseSuccessScreen(
              title: args.title,
              message: args.message,
              icon: args.icon,
              accentColor: args.accentColor,
              animate: args.animate,
              details: args.details,
              primaryActionLabel: args.primaryActionLabel,
              primaryActionIcon: args.primaryActionIcon,
              onPrimaryAction: () => args.onPrimaryAction(context),
              secondaryActionLabel: args.secondaryActionLabel,
              secondaryActionIcon: args.secondaryActionIcon,
              onSecondaryAction: args.onSecondaryAction != null
                  ? () => args.onSecondaryAction!(context)
                  : null,
            ),
          );
        },
      ),
      // ── Pages secondaires Événements ─────────────────────────────────────
      GoRoute(
        path: AppRoutes.eventCreate,
        name: 'eventCreate',
        pageBuilder: (context, state) =>
            _fadePage(state, const EventCreatePage()),
      ),
      GoRoute(
        path: '/events/:id',
        name: 'eventDetail',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, EventDetailPage(eventId: id));
        },
      ),
      GoRoute(
        path: '/events/:id/edit',
        name: 'eventEdit',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, EventEditPage(eventId: id));
        },
      ),
      // ── Module Contributions ──────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.contributions,
        name: 'contributions',
        pageBuilder: (context, state) =>
            _fadePage(state, const ContributionListPage()),
      ),
      GoRoute(
        path: AppRoutes.contributionCreate,
        name: 'contributionCreate',
        pageBuilder: (context, state) =>
            _fadePage(state, const ContributionCreatePage()),
      ),
      GoRoute(
        path: '/contributions/:id',
        name: 'contributionDetail',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, ContributionDetailPage(contributionId: id));
        },
      ),
      GoRoute(
        path: '/contributions/:id/edit',
        name: 'contributionEdit',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, ContributionEditPage(contributionId: id));
        },
      ),
      // ── Module Dépenses ───────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.expenses,
        name: 'expenses',
        pageBuilder: (context, state) =>
            _fadePage(state, const ExpenseListPage()),
      ),
      GoRoute(
        path: AppRoutes.expenseCreate,
        name: 'expenseCreate',
        pageBuilder: (context, state) =>
            _fadePage(state, const ExpenseCreatePage()),
      ),
      GoRoute(
        path: '/expenses/:id',
        name: 'expenseDetail',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, ExpenseDetailPage(expenseId: id));
        },
      ),
      GoRoute(
        path: '/expenses/:id/edit',
        name: 'expenseEdit',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, ExpenseEditPage(expenseId: id));
        },
      ),
      // ── Module Rapports financiers PDF ────────────────────────────────────
      GoRoute(
        path: AppRoutes.reports,
        name: 'reports',
        pageBuilder: (context, state) =>
            _fadePage(state, const FinancialReportPage()),
      ),
      // ── Module Administration des utilisateurs ────────────────────────────
      // `/admin/users/create` doit précéder `/admin/users/:id`.
      GoRoute(
        path: AppRoutes.users,
        name: 'users',
        pageBuilder: (context, state) =>
            _fadePage(state, const UserListPage()),
      ),
      GoRoute(
        path: AppRoutes.userCreate,
        name: 'userCreate',
        pageBuilder: (context, state) =>
            _fadePage(state, const UserCreatePage()),
      ),
      GoRoute(
        path: '/admin/users/:id',
        name: 'userDetail',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, UserDetailPage(userId: id));
        },
      ),
      GoRoute(
        path: '/admin/users/:id/edit',
        name: 'userEdit',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return _fadePage(state, const _NotFoundPage());
          }
          return _fadePage(state, UserEditPage(userId: id));
        },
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

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          'Page introuvable.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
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

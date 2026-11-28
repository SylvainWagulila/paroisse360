import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../pages/foundation_page.dart';

/// Router central de l'application.
///
/// Les routes métier et les guards d'authentification seront ajoutés ici
/// au fur et à mesure de l'implémentation des modules.
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'foundation',
      builder: (context, state) => const FoundationPage(),
    ),
  ],
  errorBuilder: (context, state) => _RouteErrorPage(
    message: state.error?.toString() ?? 'Page introuvable.',
  ),
);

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

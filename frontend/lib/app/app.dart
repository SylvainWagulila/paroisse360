import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'router/app_router.dart';

class ParoisseApp extends ConsumerStatefulWidget {
  const ParoisseApp({super.key, this.router});

  /// Injection possible du router pour les tests.
  final GoRouter? router;

  @override
  ConsumerState<ParoisseApp> createState() => _ParoisseAppState();
}

class _ParoisseAppState extends ConsumerState<ParoisseApp> {
  @override
  void initState() {
    super.initState();

    // Démarre la vérification de session après le premier frame, pendant que
    // l'animation du splash est déjà visible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(authControllerProvider.notifier).bootstrap();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = widget.router ?? ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Paroisse360',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.lightTheme,
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}

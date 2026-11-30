import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/splash_providers.dart';
import 'paroisse_splash_screen.dart';

/// Écran d'entrée : joue l'animation de marque puis signale sa fin au router.
class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ParoisseSplashScreen(
      onFinished: () {
        ref.read(splashCompletedProvider.notifier).complete();
      },
    );
  }
}

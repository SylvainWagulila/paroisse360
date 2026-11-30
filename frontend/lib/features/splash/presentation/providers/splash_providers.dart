import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Indique que l'animation du splash est terminée.
///
/// Le router attend ce signal avant de quitter le splash, même si la
/// vérification de session est déjà terminée.
final splashCompletedProvider =
    NotifierProvider<SplashCompletedController, bool>(
      SplashCompletedController.new,
    );

class SplashCompletedController extends Notifier<bool> {
  @override
  bool build() => false;

  void complete() {
    if (!state) state = true;
  }
}

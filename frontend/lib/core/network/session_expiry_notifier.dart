import 'package:flutter/foundation.dart';

/// Signal applicatif émis lorsqu'une requête authentifiée reçoit un 401.
///
/// Ce composant découple le client HTTP de la gestion d'état d'authentification
/// et évite toute dépendance circulaire entre les providers Dio et Auth.
class SessionExpiryNotifier extends ChangeNotifier {
  void notifyUnauthorized() => notifyListeners();
}

import '../../data/models/auth_session.dart';
import '../../data/models/auth_user.dart';

/// Contrat d'accès aux données d'authentification.
abstract interface class AuthRepository {
  /// Authentifie l'utilisateur et conserve le token dans le stockage sécurisé.
  Future<AuthSession> login({
    required String email,
    required String password,
  });

  /// Vérifie la session courante via `GET /auth/me`.
  Future<AuthUser> fetchCurrentUser();

  /// Révoque le token côté backend puis purge la session locale.
  Future<void> logout();

  /// Indique si un token est présent dans le stockage sécurisé.
  Future<bool> hasStoredToken();

  /// Supprime la session locale sans appel réseau.
  Future<void> clearSession();
}

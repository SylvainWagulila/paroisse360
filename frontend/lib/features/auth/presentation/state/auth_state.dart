import 'package:flutter/foundation.dart';

import '../../data/models/auth_user.dart';
import '../../domain/exceptions/auth_failure.dart';

/// États possibles de la session d'authentification.
enum AuthStatus {
  /// Lecture du stockage sécurisé et vérification `/auth/me` en cours.
  initializing,

  /// Aucun token valide : l'utilisateur doit se connecter.
  unauthenticated,

  /// Requête de connexion en cours.
  authenticating,

  /// Session vérifiée par le backend.
  authenticated,

  /// Le backend est injoignable : la session ne peut pas être vérifiée.
  sessionCheckFailed,
}

@immutable
class AuthState {
  const AuthState._({
    required this.status,
    this.user,
    this.failure,
    this.notice,
    this.isLoggingOut = false,
  });

  const AuthState.initializing() : this._(status: AuthStatus.initializing);

  const AuthState.authenticating() : this._(status: AuthStatus.authenticating);

  const AuthState.unauthenticated({AuthFailure? failure, String? notice})
    : this._(
        status: AuthStatus.unauthenticated,
        failure: failure,
        notice: notice,
      );

  const AuthState.authenticated(AuthUser user)
    : this._(status: AuthStatus.authenticated, user: user);

  const AuthState.sessionCheckFailed(AuthFailure failure)
    : this._(status: AuthStatus.sessionCheckFailed, failure: failure);

  final AuthStatus status;
  final AuthUser? user;

  /// Erreur de connexion ou erreur de vérification de session.
  final AuthFailure? failure;

  /// Message informatif (ex. session expirée).
  final String? notice;

  final bool isLoggingOut;

  bool get isInitializing => status == AuthStatus.initializing;

  bool get isAuthenticating => status == AuthStatus.authenticating;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  bool get isUnauthenticated => status == AuthStatus.unauthenticated;

  bool get isSessionCheckFailed =>
      status == AuthStatus.sessionCheckFailed;

  bool get hasLoginError =>
      status == AuthStatus.unauthenticated && failure != null;

  AuthState withLoggingOut(bool value) {
    return AuthState._(
      status: status,
      user: user,
      failure: failure,
      notice: notice,
      isLoggingOut: value,
    );
  }

  @override
  String toString() => 'AuthState($status, user: $user)';
}

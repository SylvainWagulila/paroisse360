import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/app_providers.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/exceptions/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../state/auth_state.dart';

/// Source de données HTTP du module d'authentification.
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(dioProvider));
});

/// Repository d'authentification de production.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});

/// État de session global de l'application.
final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Orchestration de la session : démarrage, login, logout, expiration.
class AuthController extends Notifier<AuthState> {
  bool _handlingUnauthorized = false;
  bool _disposed = false;

  bool get _active => !_disposed;

  @override
  AuthState build() {
    final sessionExpiry = ref.read(sessionExpiryProvider);

    void onSessionExpired() {
      unawaited(handleUnauthorized());
    }

    sessionExpiry.addListener(onSessionExpired);
    ref.onDispose(() {
      _disposed = true;
      sessionExpiry.removeListener(onSessionExpired);
    });

    return const AuthState.initializing();
  }

  /// Vérifie la session au démarrage ou après une erreur réseau.
  Future<void> bootstrap() async {
    if (!_active) return;

    state = const AuthState.initializing();
    final repository = ref.read(authRepositoryProvider);

    final hasToken = await repository.hasStoredToken();

    if (!hasToken) {
      if (_active) state = const AuthState.unauthenticated();
      return;
    }

    try {
      final user = await repository.fetchCurrentUser();
      if (_active) state = AuthState.authenticated(user);
    } on AuthFailure catch (failure) {
      if (failure.isSessionInvalid) {
        await _clearSession(repository);
        if (_active) {
          state = AuthState.unauthenticated(notice: failure.message);
        }
      } else if (_active) {
        // Backend temporairement inaccessible : le token est conservé et
        // l'utilisateur peut réessayer sans être déconnecté.
        state = AuthState.sessionCheckFailed(failure);
      }
    } on Exception {
      if (_active) {
        state = AuthState.sessionCheckFailed(AuthFailure.unknown());
      }
    }
  }

  /// Connecte l'utilisateur et persiste le token de façon sécurisée.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    if (!_active || state.isAuthenticating) return;

    state = const AuthState.authenticating();

    try {
      final session = await ref
          .read(authRepositoryProvider)
          .login(email: email.trim(), password: password);

      if (_active) state = AuthState.authenticated(session.user);
    } on AuthFailure catch (failure) {
      if (_active) state = AuthState.unauthenticated(failure: failure);
    } on Exception {
      if (_active) {
        state = AuthState.unauthenticated(failure: AuthFailure.unknown());
      }
    }
  }

  /// Révoque le token backend puis purge toujours la session locale.
  Future<void> logout() async {
    if (!_active || state.isLoggingOut) return;

    state = state.withLoggingOut(true);

    try {
      await ref.read(authRepositoryProvider).logout();
    } on Exception {
      // La déconnexion locale reste garantie par le repository.
    } finally {
      if (_active) state = const AuthState.unauthenticated();
    }
  }

  /// Invalide la session après un 401 sur une requête authentifiée.
  Future<void> handleUnauthorized() async {
    if (!_active ||
        _handlingUnauthorized ||
        state.isLoggingOut ||
        state.isUnauthenticated) {
      return;
    }

    _handlingUnauthorized = true;

    try {
      await _clearSession(ref.read(authRepositoryProvider));
      if (_active) {
        state = const AuthState.unauthenticated(
          notice: 'Votre session a expiré. Veuillez vous reconnecter.',
        );
      }
    } finally {
      _handlingUnauthorized = false;
    }
  }

  /// Efface l'erreur de connexion lorsque l'utilisateur modifie le formulaire.
  void clearLoginError() {
    if (!_active || !state.hasLoginError) return;
    state = AuthState.unauthenticated(notice: state.notice);
  }

  Future<void> _clearSession(AuthRepository repository) async {
    try {
      await repository.clearSession();
    } on Exception {
      // Une erreur de stockage ne doit pas empêcher la navigation vers login.
    }
  }
}

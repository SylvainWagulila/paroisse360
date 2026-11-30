import '../../../../core/storage/token_storage.dart';
import '../../domain/exceptions/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_session.dart';
import '../models/auth_user.dart';

/// Implémentation du repository d'authentification.
///
/// Le token n'est écrit qu'après une connexion réussie. En cas d'échec de
/// l'écriture sécurisée, la connexion est considérée comme échouée afin de ne
/// jamais prétendre que la session est persistée.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._remoteDataSource,
    required this._tokenStorage,
  });

  final AuthRemoteDataSource _remoteDataSource;
  final TokenStorage _tokenStorage;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final session = await _remoteDataSource.login(
      email: email,
      password: password,
    );

    try {
      await _tokenStorage.writeToken(session.token);
    } on Exception {
      throw AuthFailure.storage();
    }

    return session;
  }

  @override
  Future<AuthUser> fetchCurrentUser() => _remoteDataSource.me();

  @override
  Future<void> logout() async {
    try {
      final hasToken = await _tokenStorage.hasToken();

      if (hasToken) {
        // Une erreur réseau ne doit jamais empêcher la déconnexion locale.
        try {
          await _remoteDataSource.logout();
        } on AuthFailure {
          // Token déjà révoqué ou backend indisponible : on poursuit.
        }
      }
    } finally {
      await _tokenStorage.clearToken();
    }
  }

  @override
  Future<bool> hasStoredToken() async {
    try {
      return await _tokenStorage.hasToken();
    } on Exception {
      return false;
    }
  }

  @override
  Future<void> clearSession() => _tokenStorage.clearToken();
}

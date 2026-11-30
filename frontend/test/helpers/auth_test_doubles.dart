import 'package:paroisse360/core/storage/token_storage.dart';
import 'package:paroisse360/features/auth/data/models/auth_session.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/domain/repositories/auth_repository.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';

const AuthUser testUser = AuthUser(
  id: 7,
  name: 'Marie Kabila',
  email: 'marie@paroisse.cd',
  isActive: true,
  roles: ['admin_paroisse', 'tresorier'],
  permissions: ['members.view', 'contributions.create'],
);

AuthSession testSession({String token = 'token-123'}) {
  return AuthSession(token: token, tokenType: 'Bearer', user: testUser);
}

/// Stockage de token en mémoire pour les tests.
class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage({this.token});

  String? token;
  bool failRead = false;
  bool failWrite = false;
  bool failClear = false;

  int readCount = 0;
  int writeCount = 0;
  int clearCount = 0;

  @override
  Future<String?> readToken() async {
    readCount++;
    if (failRead) throw Exception('read failure');
    return token;
  }

  @override
  Future<void> writeToken(String value) async {
    writeCount++;
    if (failWrite) throw Exception('write failure');
    token = value;
  }

  @override
  Future<void> clearToken() async {
    clearCount++;
    if (failClear) throw Exception('clear failure');
    token = null;
  }

  @override
  Future<bool> hasToken() async {
    final value = await readToken();
    return value != null && value.trim().isNotEmpty;
  }
}

/// Repository d'authentification contrôlable pour les tests.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.storedToken = false,
    this.user = testUser,
    this.loginResult,
    this.loginFailure,
    this.meFailure,
    this.logoutFailure,
    this.storedTokenFailure,
  });

  bool storedToken;
  AuthUser user;
  AuthSession? loginResult;
  Object? loginFailure;
  Object? meFailure;
  Object? logoutFailure;
  Object? storedTokenFailure;

  int loginCalls = 0;
  int meCalls = 0;
  int logoutCalls = 0;
  int clearSessionCalls = 0;
  String? lastEmail;
  String? lastPassword;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;

    if (loginFailure != null) throw loginFailure!;

    final result = loginResult ?? testSession();
    storedToken = true;
    return result;
  }

  @override
  Future<AuthUser> fetchCurrentUser() async {
    meCalls++;
    if (meFailure != null) throw meFailure!;
    return user;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    storedToken = false;
    if (logoutFailure != null) throw logoutFailure!;
  }

  @override
  Future<bool> hasStoredToken() async {
    if (storedTokenFailure != null) throw storedTokenFailure!;
    return storedToken;
  }

  @override
  Future<void> clearSession() async {
    clearSessionCalls++;
    storedToken = false;
  }
}

/// Contrôleur d'authentification dont l'état initial est imposé.
///
/// Utilisé par les tests d'interface pour rendre un écran dans un état
/// authentifié, en vérification ou en erreur, sans dépendre du bootstrap.
class FixedAuthController extends AuthController {
  FixedAuthController(this.initialState);

  final AuthState initialState;

  @override
  AuthState build() => initialState;
}

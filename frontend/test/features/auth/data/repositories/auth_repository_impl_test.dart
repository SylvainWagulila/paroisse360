import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:paroisse360/features/auth/data/models/auth_session.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:paroisse360/features/auth/domain/exceptions/auth_failure.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _FakeRemoteDataSource extends AuthRemoteDataSource {
  _FakeRemoteDataSource() : super(Dio());

  AuthSession session = testSession();
  AuthUser user = testUser;
  Object? loginFailure;
  Object? meFailure;
  Object? logoutFailure;

  int loginCalls = 0;
  int meCalls = 0;
  int logoutCalls = 0;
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
    return session;
  }

  @override
  Future<AuthUser> me() async {
    meCalls++;
    if (meFailure != null) throw meFailure!;
    return user;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    if (logoutFailure != null) throw logoutFailure!;
  }
}

void main() {
  late _FakeRemoteDataSource remote;
  late FakeTokenStorage storage;
  late AuthRepositoryImpl repository;

  setUp(() {
    remote = _FakeRemoteDataSource();
    storage = FakeTokenStorage();
    repository = AuthRepositoryImpl(
      remoteDataSource: remote,
      tokenStorage: storage,
    );
  });

  group('login', () {
    test('enregistre le token après une connexion réussie', () async {
      final session = await repository.login(
        email: 'marie@paroisse.cd',
        password: 'secret',
      );

      expect(session.token, 'token-123');
      expect(storage.token, 'token-123');
      expect(storage.writeCount, 1);
      expect(remote.loginCalls, 1);
    });

    test('échoue si le token ne peut pas être stocké', () async {
      storage.failWrite = true;

      await expectLater(
        repository.login(email: 'marie@paroisse.cd', password: 'secret'),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.type,
            'type',
            AuthFailureType.storage,
          ),
        ),
      );

      expect(storage.token, isNull);
    });

    test(
      'propage les erreurs d’authentification sans écrire de token',
      () async {
        remote.loginFailure = const AuthFailure(
          type: AuthFailureType.invalidCredentials,
          message: 'Email ou mot de passe incorrect.',
        );

        await expectLater(
          repository.login(email: 'marie@paroisse.cd', password: 'bad'),
          throwsA(isA<AuthFailure>()),
        );

        expect(storage.writeCount, 0);
      },
    );
  });

  group('session', () {
    test('récupère l’utilisateur courant', () async {
      final user = await repository.fetchCurrentUser();

      expect(user, testUser);
      expect(remote.meCalls, 1);
    });

    test('hasStoredToken reflète le stockage', () async {
      expect(await repository.hasStoredToken(), isFalse);

      storage.token = 'token-123';
      expect(await repository.hasStoredToken(), isTrue);
    });

    test('hasStoredToken renvoie false si le stockage échoue', () async {
      storage.failRead = true;

      expect(await repository.hasStoredToken(), isFalse);
    });

    test('clearSession supprime le token local', () async {
      storage.token = 'token-123';

      await repository.clearSession();

      expect(storage.token, isNull);
      expect(storage.clearCount, 1);
    });
  });

  group('logout', () {
    test('révoque le token puis purge la session locale', () async {
      storage.token = 'token-123';

      await repository.logout();

      expect(remote.logoutCalls, 1);
      expect(storage.token, isNull);
      expect(storage.clearCount, 1);
    });

    test('ne contacte pas le backend sans token', () async {
      await repository.logout();

      expect(remote.logoutCalls, 0);
      expect(storage.clearCount, 1);
    });

    test('purge toujours la session locale si le backend échoue', () async {
      storage.token = 'token-123';
      remote.logoutFailure = const AuthFailure(
        type: AuthFailureType.network,
        message: 'Backend indisponible.',
      );

      await repository.logout();

      expect(storage.token, isNull);
      expect(storage.clearCount, 1);
    });
  });
}

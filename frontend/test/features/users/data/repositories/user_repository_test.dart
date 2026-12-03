import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/users/data/datasources/user_remote_data_source.dart';
import 'package:paroisse360/features/users/data/models/user_model.dart';
import 'package:paroisse360/features/users/data/repositories/user_repository_impl.dart';

class _FakeUserRemoteDataSource extends UserRemoteDataSource {
  _FakeUserRemoteDataSource() : super(Dio());

  UserPage? pageResult;
  UserModel? userResult;
  List<UserRoleOption>? rolesResult;
  Object? failure;

  UserListParams? lastParams;
  int? lastId;
  Map<String, dynamic>? lastData;
  List<String>? lastRoles;
  bool? lastIsActive;

  @override
  Future<UserPage> list(UserListParams params) async {
    lastParams = params;
    if (failure != null) throw failure!;
    return pageResult!;
  }

  @override
  Future<List<UserRoleOption>> roles() async {
    if (failure != null) throw failure!;
    return rolesResult ?? const [];
  }

  @override
  Future<UserModel> show(int id) async {
    lastId = id;
    if (failure != null) throw failure!;
    return userResult!;
  }

  @override
  Future<UserModel> create(Map<String, dynamic> data) async {
    lastData = data;
    if (failure != null) throw failure!;
    return userResult!;
  }

  @override
  Future<UserModel> update(int id, Map<String, dynamic> data) async {
    lastId = id;
    lastData = data;
    if (failure != null) throw failure!;
    return userResult!;
  }

  @override
  Future<UserModel> updateRoles(int id, List<String> roles) async {
    lastId = id;
    lastRoles = roles;
    if (failure != null) throw failure!;
    return userResult!;
  }

  @override
  Future<UserModel> updateStatus(int id, {required bool isActive}) async {
    lastId = id;
    lastIsActive = isActive;
    if (failure != null) throw failure!;
    return userResult!;
  }
}

void main() {
  late _FakeUserRemoteDataSource dataSource;
  late UserRepositoryImpl repository;

  const sampleUser = UserModel(
    id: 3,
    name: 'Admin Test',
    username: 'admin',
    email: 'admin@paroisse.cd',
    isActive: true,
    roles: ['admin_paroisse'],
  );

  setUp(() {
    dataSource = _FakeUserRemoteDataSource();
    repository = UserRepositoryImpl(dataSource);
  });

  test('list délègue les paramètres à la source distante', () async {
    const params = UserListParams(search: 'admin', role: 'admin_paroisse');
    dataSource.pageResult = const UserPage(
      users: [sampleUser],
      currentPage: 1,
      lastPage: 1,
      total: 1,
      perPage: 20,
    );

    final result = await repository.list(params);

    expect(dataSource.lastParams, params);
    expect(result.users, [sampleUser]);
  });

  test('roles retourne le catalogue distant', () async {
    dataSource.rolesResult = const [
      UserRoleOption(
        name: 'secretaire',
        permissions: ['members.view'],
        assignable: true,
      ),
    ];

    final result = await repository.roles();

    expect(result.single.name, 'secretaire');
  });

  test('show délègue l’identifiant', () async {
    dataSource.userResult = sampleUser;

    final result = await repository.show(42);

    expect(dataSource.lastId, 42);
    expect(result, sampleUser);
  });

  test('create transmet les données', () async {
    final payload = {'name': 'Nouveau', 'roles': ['secretaire']};
    dataSource.userResult = sampleUser;

    final result = await repository.create(payload);

    expect(dataSource.lastData, payload);
    expect(result, sampleUser);
  });

  test('update transmet l’identifiant et les données', () async {
    final payload = {'name': 'Modifié'};
    dataSource.userResult = sampleUser;

    final result = await repository.update(3, payload);

    expect(dataSource.lastId, 3);
    expect(dataSource.lastData, payload);
    expect(result, sampleUser);
  });

  test('updateRoles transmet la liste des rôles', () async {
    dataSource.userResult = sampleUser;

    final result = await repository.updateRoles(3, const ['tresorier']);

    expect(dataSource.lastId, 3);
    expect(dataSource.lastRoles, ['tresorier']);
    expect(result, sampleUser);
  });

  test('updateStatus transmet le statut', () async {
    dataSource.userResult = sampleUser.copyWith(isActive: false);

    final result = await repository.updateStatus(3, isActive: false);

    expect(dataSource.lastId, 3);
    expect(dataSource.lastIsActive, isFalse);
    expect(result.isActive, isFalse);
  });

  test('propage les ApiException de la source distante', () async {
    dataSource.failure = const ApiException(
      message: 'Conflit.',
      statusCode: 409,
      code: 'LAST_ADMIN_PROTECTED',
    );

    await expectLater(
      repository.updateStatus(3, isActive: false),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.code, 'code', 'LAST_ADMIN_PROTECTED'),
      ),
    );
  });
}

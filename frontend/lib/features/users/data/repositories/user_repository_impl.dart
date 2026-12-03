import '../../data/datasources/user_remote_data_source.dart';
import '../../data/models/user_model.dart';

/// Repository de l'administration des utilisateurs.
///
/// L'interface permet de substituer la source de données réelle par un double
/// de test sans modifier les providers ni les écrans.
abstract interface class UserRepository {
  Future<UserPage> list(UserListParams params);
  Future<List<UserRoleOption>> roles();
  Future<UserModel> show(int id);
  Future<UserModel> create(Map<String, dynamic> data);
  Future<UserModel> update(int id, Map<String, dynamic> data);
  Future<UserModel> updateRoles(int id, List<String> roles);
  Future<UserModel> updateStatus(int id, {required bool isActive});
}

/// Implémentation concrète utilisant [UserRemoteDataSource].
class UserRepositoryImpl implements UserRepository {
  UserRepositoryImpl(this._dataSource);

  final UserRemoteDataSource _dataSource;

  @override
  Future<UserPage> list(UserListParams params) => _dataSource.list(params);

  @override
  Future<List<UserRoleOption>> roles() => _dataSource.roles();

  @override
  Future<UserModel> show(int id) => _dataSource.show(id);

  @override
  Future<UserModel> create(Map<String, dynamic> data) =>
      _dataSource.create(data);

  @override
  Future<UserModel> update(int id, Map<String, dynamic> data) =>
      _dataSource.update(id, data);

  @override
  Future<UserModel> updateRoles(int id, List<String> roles) =>
      _dataSource.updateRoles(id, roles);

  @override
  Future<UserModel> updateStatus(int id, {required bool isActive}) =>
      _dataSource.updateStatus(id, isActive: isActive);
}

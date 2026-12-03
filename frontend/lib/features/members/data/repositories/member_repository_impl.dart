import 'dart:typed_data';

import '../../data/datasources/member_remote_data_source.dart';
import '../../data/models/member_card_model.dart';
import '../../data/models/member_model.dart';

/// Repository du module Membres.
///
/// Interface permettant de substituer la source de données réelle par un mock
/// dans les tests.
abstract interface class MemberRepository {
  Future<MemberPage> list(MemberListParams params);
  Future<MemberModel> show(int id);
  Future<MemberModel> create(Map<String, dynamic> data);
  Future<MemberModel> update(int id, Map<String, dynamic> data);
  Future<MemberModel> archive(int id, {String? reason});
  Future<MemberModel> restore(int id);
  Future<Uint8List> fetchPhotoBytes(int id);
  Future<MemberModel> uploadPhoto(
    int id, {
    required String filePath,
    required String fileName,
  });
  Future<MemberModel> deletePhoto(int id);
  Future<MemberCardDocument> downloadCardPdf(
    int id, {
    required String fallbackFileName,
  });
}

/// Implémentation concrète utilisant [MemberRemoteDataSource].
class MemberRepositoryImpl implements MemberRepository {
  MemberRepositoryImpl(this._dataSource);

  final MemberRemoteDataSource _dataSource;

  @override
  Future<MemberPage> list(MemberListParams params) => _dataSource.list(params);

  @override
  Future<MemberModel> show(int id) => _dataSource.show(id);

  @override
  Future<MemberModel> create(Map<String, dynamic> data) =>
      _dataSource.create(data);

  @override
  Future<MemberModel> update(int id, Map<String, dynamic> data) =>
      _dataSource.update(id, data);

  @override
  Future<MemberModel> archive(int id, {String? reason}) =>
      _dataSource.archive(id, reason: reason);

  @override
  Future<MemberModel> restore(int id) => _dataSource.restore(id);

  @override
  Future<Uint8List> fetchPhotoBytes(int id) => _dataSource.fetchPhotoBytes(id);

  @override
  Future<MemberModel> uploadPhoto(
    int id, {
    required String filePath,
    required String fileName,
  }) => _dataSource.uploadPhoto(id, filePath: filePath, fileName: fileName);

  @override
  Future<MemberModel> deletePhoto(int id) => _dataSource.deletePhoto(id);

  @override
  Future<MemberCardDocument> downloadCardPdf(
    int id, {
    required String fallbackFileName,
  }) => _dataSource.downloadCardPdf(id, fallbackFileName: fallbackFileName);
}


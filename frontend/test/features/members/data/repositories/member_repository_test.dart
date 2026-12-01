import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/members/data/datasources/member_remote_data_source.dart';
import 'package:paroisse360/features/members/data/models/member_model.dart';
import 'package:paroisse360/features/members/data/repositories/member_repository_impl.dart';

class _FakeMemberRemoteDataSource extends MemberRemoteDataSource {
  _FakeMemberRemoteDataSource() : super(Dio());

  MemberPage? pageResult;
  MemberModel? memberResult;
  Object? failure;

  MemberListParams? lastParams;
  int? lastId;
  Map<String, dynamic>? lastData;
  String? lastReason;

  @override
  Future<MemberPage> list(MemberListParams params) async {
    lastParams = params;
    if (failure != null) throw failure!;
    return pageResult!;
  }

  @override
  Future<MemberModel> show(int id) async {
    lastId = id;
    if (failure != null) throw failure!;
    return memberResult!;
  }

  @override
  Future<MemberModel> create(Map<String, dynamic> data) async {
    lastData = data;
    if (failure != null) throw failure!;
    return memberResult!;
  }

  @override
  Future<MemberModel> update(int id, Map<String, dynamic> data) async {
    lastId = id;
    lastData = data;
    if (failure != null) throw failure!;
    return memberResult!;
  }

  @override
  Future<MemberModel> archive(int id, {String? reason}) async {
    lastId = id;
    lastReason = reason;
    if (failure != null) throw failure!;
    return memberResult!;
  }

  @override
  Future<MemberModel> restore(int id) async {
    lastId = id;
    if (failure != null) throw failure!;
    return memberResult!;
  }
}

void main() {
  late _FakeMemberRemoteDataSource dataSource;
  late MemberRepositoryImpl repository;

  const sampleMember = MemberModel(
    id: 1,
    memberNumber: 'MEM-000001',
    lastName: 'MBALA',
    firstName: 'Jean',
    fullName: 'MBALA Jean',
    status: 'active',
    createdAt: '2026-01-01T10:00:00Z',
  );

  setUp(() {
    dataSource = _FakeMemberRemoteDataSource();
    repository = MemberRepositoryImpl(dataSource);
  });

  test('list délègue les paramètres à la source distante', () async {
    const params = MemberListParams(search: 'Jean', status: 'active', page: 2);
    dataSource.pageResult = const MemberPage(
      members: [sampleMember],
      currentPage: 2,
      lastPage: 3,
      total: 45,
      perPage: 20,
    );

    final result = await repository.list(params);

    expect(dataSource.lastParams, params);
    expect(result.members, [sampleMember]);
    expect(result.currentPage, 2);
  });

  test('show délègue l’identifiant à la source distante', () async {
    dataSource.memberResult = sampleMember;

    final result = await repository.show(42);

    expect(dataSource.lastId, 42);
    expect(result, sampleMember);
  });

  test('create transmet les données et retourne le fidèle créé', () async {
    final payload = {'last_name': 'MBALA', 'first_name': 'Jean'};
    dataSource.memberResult = sampleMember;

    final result = await repository.create(payload);

    expect(dataSource.lastData, payload);
    expect(result, sampleMember);
  });

  test('update transmet l’identifiant et les données', () async {
    final payload = {'last_name': 'MBALA', 'first_name': 'Pierre'};
    final updated = sampleMember.copyWith(firstName: 'Pierre');
    dataSource.memberResult = updated;

    final result = await repository.update(1, payload);

    expect(dataSource.lastId, 1);
    expect(dataSource.lastData, payload);
    expect(result, updated);
  });

  test('archive transmet l’identifiant et le motif optionnel', () async {
    final archived = sampleMember.copyWith(status: 'archived');
    dataSource.memberResult = archived;

    final result = await repository.archive(1, reason: 'Déménagement');

    expect(dataSource.lastId, 1);
    expect(dataSource.lastReason, 'Déménagement');
    expect(result.isArchived, isTrue);
  });

  test('restore transmet l’identifiant à la source distante', () async {
    dataSource.memberResult = sampleMember;

    final result = await repository.restore(1);

    expect(dataSource.lastId, 1);
    expect(result.isActive, isTrue);
  });

  test('propage les erreurs ApiException de la source distante', () async {
    dataSource.failure = const ApiException(
      message: 'Validation invalide.',
      statusCode: 422,
      validationErrors: {
        'last_name': ['Le nom est requis.'],
      },
    );

    await expectLater(
      repository.create({}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.isValidationError, 'isValidationError', isTrue),
      ),
    );
  });
}


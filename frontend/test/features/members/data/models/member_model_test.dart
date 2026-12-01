import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/members/data/models/member_model.dart';

void main() {
  // ─── Données de test ─────────────────────────────────────────────────────

  final Map<String, dynamic> activeMemberJson = {
    'id': 1,
    'member_number': 'MEM-000001',
    'last_name': 'MBALA',
    'post_name': 'wa Nkosi',
    'first_name': 'Jean',
    'full_name': 'MBALA wa Nkosi Jean',
    'phone': '+243812345678',
    'email': 'jean.mbala@example.com',
    'gender': 'male',
    'birth_date': '1985-04-12',
    'address': '12 avenue de la Paix, Kinshasa',
    'registration_date': '2020-01-15',
    'notes': 'Membre fondateur',
    'status': 'active',
    'archived_at': null,
    'archived_by': null,
    'archived_by_user': null,
    'groups': [],
    'created_at': '2020-01-15T10:00:00.000000Z',
    'updated_at': '2024-06-01T08:30:00.000000Z',
  };

  final Map<String, dynamic> archivedMemberJson = {
    'id': 2,
    'member_number': 'MEM-000002',
    'last_name': 'LUMU',
    'post_name': null,
    'first_name': 'Marie',
    'full_name': 'LUMU Marie',
    'phone': null,
    'email': null,
    'gender': 'female',
    'birth_date': null,
    'address': null,
    'registration_date': '2019-03-10',
    'notes': null,
    'status': 'archived',
    'archived_at': '2025-01-20T12:00:00.000000Z',
    'archived_by': 7,
    'archived_by_user': {'id': 7, 'name': 'Admin Test'},
    'groups': [
      {'id': 1, 'name': 'Chorale'},
    ],
    'created_at': '2019-03-10T09:00:00.000000Z',
    'updated_at': '2025-01-20T12:00:00.000000Z',
  };

  final Map<String, dynamic> paginationJson = {
    'data': [activeMemberJson, archivedMemberJson],
    'meta': {
      'current_page': 1,
      'last_page': 3,
      'per_page': 20,
      'total': 55,
    },
  };

  // ─── MemberModel ──────────────────────────────────────────────────────────

  group('MemberModel', () {
    group('fromJson — membre actif complet', () {
      late MemberModel member;

      setUp(() => member = MemberModel.fromJson(activeMemberJson));

      test('parse les champs obligatoires', () {
        expect(member.id, 1);
        expect(member.memberNumber, 'MEM-000001');
        expect(member.lastName, 'MBALA');
        expect(member.firstName, 'Jean');
        expect(member.fullName, 'MBALA wa Nkosi Jean');
        expect(member.status, 'active');
      });

      test('parse les champs optionnels', () {
        expect(member.postName, 'wa Nkosi');
        expect(member.phone, '+243812345678');
        expect(member.email, 'jean.mbala@example.com');
        expect(member.gender, 'male');
        expect(member.birthDate, '1985-04-12');
        expect(member.address, '12 avenue de la Paix, Kinshasa');
        expect(member.registrationDate, '2020-01-15');
        expect(member.notes, 'Membre fondateur');
      });

      test('isActive est vrai pour un membre actif', () {
        expect(member.isActive, isTrue);
        expect(member.isArchived, isFalse);
      });

      test('genderLabel est "Masculin" pour male', () {
        expect(member.genderLabel, 'Masculin');
      });

      test('les groupes vides sont une liste vide', () {
        expect(member.groups, isEmpty);
      });
    });

    group('fromJson — membre archivé avec champs optionnels null', () {
      late MemberModel member;

      setUp(() => member = MemberModel.fromJson(archivedMemberJson));

      test('parse le statut archivé', () {
        expect(member.status, 'archived');
        expect(member.isArchived, isTrue);
        expect(member.isActive, isFalse);
      });

      test('les champs optionnels manquants sont null', () {
        expect(member.postName, isNull);
        expect(member.phone, isNull);
        expect(member.email, isNull);
        expect(member.birthDate, isNull);
        expect(member.address, isNull);
        expect(member.notes, isNull);
      });

      test('parse les informations d\'archivage', () {
        expect(member.archivedBy, 7);
        expect(member.archivedByUser, isNotNull);
        expect(member.archivedByUser!['name'], 'Admin Test');
      });

      test('parse les groupes', () {
        expect(member.groups, hasLength(1));
        expect(member.groups.first['name'], 'Chorale');
      });

      test('genderLabel est "Féminin" pour female', () {
        expect(member.genderLabel, 'Féminin');
      });
    });

    test('genderLabel est "Non renseigné" quand gender est null', () {
      final m = MemberModel.fromJson({...activeMemberJson, 'gender': null});
      expect(m.genderLabel, 'Non renseigné');
    });

    test('fromJson lève FormatException si id manquant', () {
      expect(
        () => MemberModel.fromJson({
          'member_number': 'MEM-X',
          'last_name': 'TEST',
          'first_name': 'Test',
          'status': 'active',
        }),
        throwsFormatException,
      );
    });

    test('fromJson lève FormatException si status manquant', () {
      expect(
        () => MemberModel.fromJson({
          'id': 1,
          'member_number': 'MEM-X',
          'last_name': 'TEST',
          'first_name': 'Test',
        }),
        throwsFormatException,
      );
    });

    test('copyWith remplace les champs fournis', () {
      final m = MemberModel.fromJson(activeMemberJson);
      final copy = m.copyWith(firstName: 'Pierre', status: 'archived');
      expect(copy.firstName, 'Pierre');
      expect(copy.status, 'archived');
      expect(copy.lastName, m.lastName); // inchangé
    });

    test('deux instances avec même id/status/updatedAt sont égales', () {
      final a = MemberModel.fromJson(activeMemberJson);
      final b = MemberModel.fromJson(activeMemberJson);
      expect(a, equals(b));
    });
  });

  // ─── MemberPage ──────────────────────────────────────────────────────────

  group('MemberPage', () {
    test('fromJson parse la pagination correctement', () {
      final page = MemberPage.fromJson(paginationJson);
      expect(page.members, hasLength(2));
      expect(page.currentPage, 1);
      expect(page.lastPage, 3);
      expect(page.total, 55);
      expect(page.perPage, 20);
      expect(page.hasNextPage, isTrue);
    });

    test('hasNextPage est false quand on est à la dernière page', () {
      final json = {
        'data': [activeMemberJson],
        'meta': {
          'current_page': 3,
          'last_page': 3,
          'per_page': 20,
          'total': 45,
        },
      };
      final page = MemberPage.fromJson(json);
      expect(page.hasNextPage, isFalse);
    });

    test('fromJson lève FormatException si data est absent', () {
      expect(
        () => MemberPage.fromJson({'meta': {'current_page': 1, 'last_page': 1, 'per_page': 20, 'total': 0}}),
        throwsFormatException,
      );
    });

    test('fromJson lève FormatException si meta est absent', () {
      expect(
        () => MemberPage.fromJson({'data': []}),
        throwsFormatException,
      );
    });
  });

  // ─── MemberListParams ─────────────────────────────────────────────────────

  group('MemberListParams', () {
    test('toQueryParameters inclut les paramètres non-null', () {
      const params = MemberListParams(
        search: 'Jean',
        status: 'active',
        gender: 'male',
        page: 2,
        perPage: 15,
      );
      final query = params.toQueryParameters();
      expect(query['search'], 'Jean');
      expect(query['status'], 'active');
      expect(query['gender'], 'male');
      expect(query['page'], 2);
      expect(query['per_page'], 15);
    });

    test('toQueryParameters exclut les champs null', () {
      const params = MemberListParams(status: 'active');
      final query = params.toQueryParameters();
      expect(query.containsKey('search'), isFalse);
      expect(query.containsKey('gender'), isFalse);
      expect(query.containsKey('group_id'), isFalse);
    });

    test('resetPage remet page à 1', () {
      const params = MemberListParams(page: 5, search: 'Marie');
      final reset = params.resetPage();
      expect(reset.page, 1);
      expect(reset.search, 'Marie'); // conservé
    });

    test('atPage change uniquement la page', () {
      const params = MemberListParams(search: 'Paul', page: 1);
      final next = params.atPage(3);
      expect(next.page, 3);
      expect(next.search, 'Paul');
    });

    test('clearSearch remet search à null', () {
      const params = MemberListParams(search: 'Jean');
      final cleared = params.copyWith(clearSearch: true);
      expect(cleared.search, isNull);
    });

    test('deux params identiques sont égaux', () {
      const a = MemberListParams(search: 'Jean', status: 'active', page: 1);
      const b = MemberListParams(search: 'Jean', status: 'active', page: 1);
      expect(a, equals(b));
    });
  });
}


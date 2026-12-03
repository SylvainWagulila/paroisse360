import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/users/data/models/user_model.dart';

void main() {
  // ─── Données de test ─────────────────────────────────────────────────────

  final Map<String, dynamic> fullUserJson = {
    'id': 7,
    'name': 'Marie Kabila',
    'username': 'mkabila',
    'email': 'marie@paroisse.cd',
    'phone': '+243810000007',
    'is_active': true,
    'last_login_at': '2026-11-30T08:15:00.000000Z',
    'roles': ['admin_paroisse', 'tresorier'],
    'permissions': ['users.view', 'users.create', 'members.view'],
    'created_at': '2025-01-10T09:00:00.000000Z',
    'updated_at': '2026-11-30T08:15:00.000000Z',
  };

  final Map<String, dynamic> minimalUserJson = {
    'id': 8,
    'name': 'Compte Historique',
    'username': null,
    'email': null,
    'phone': null,
    'is_active': false,
    'last_login_at': null,
    'roles': [],
    'permissions': [],
    'created_at': null,
    'updated_at': null,
  };

  group('UserModel.fromJson', () {
    test('parse tous les champs d’un compte complet', () {
      final user = UserModel.fromJson(fullUserJson);

      expect(user.id, 7);
      expect(user.name, 'Marie Kabila');
      expect(user.username, 'mkabila');
      expect(user.email, 'marie@paroisse.cd');
      expect(user.phone, '+243810000007');
      expect(user.isActive, isTrue);
      expect(user.lastLoginAt, '2026-11-30T08:15:00.000000Z');
      expect(user.roles, ['admin_paroisse', 'tresorier']);
      expect(user.permissions, contains('users.create'));
      expect(user.isAdministrator, isTrue);
      expect(user.hasRole('tresorier'), isTrue);
      expect(user.hasPermission('users.view'), isTrue);
    });

    test('tolère les champs optionnels absents ou nuls', () {
      final user = UserModel.fromJson(minimalUserJson);

      expect(user.username, isNull);
      expect(user.email, isNull);
      expect(user.phone, isNull);
      expect(user.isActive, isFalse);
      expect(user.lastLoginAt, isNull);
      expect(user.roles, isEmpty);
      expect(user.permissions, isEmpty);
      expect(user.isAdministrator, isFalse);
    });

    test('lève une FormatException si les champs obligatoires manquent', () {
      expect(
        () => UserModel.fromJson({'id': 1}),
        throwsA(isA<FormatException>()),
      );
    });

    test('le nom d’utilisateur est prioritaire comme identifiant', () {
      expect(UserModel.fromJson(fullUserJson).loginIdentifier, 'mkabila');
    });

    test('l’email sert d’identifiant quand le username est absent', () {
      final user = UserModel.fromJson({
        ...minimalUserJson,
        'email': 'historique@paroisse.cd',
      });
      expect(user.loginIdentifier, 'historique@paroisse.cd');
    });

    test('un identifiant de secours est fourni sans username ni email', () {
      expect(UserModel.fromJson(minimalUserJson).loginIdentifier, 'Compte #8');
    });

    test('calcule les initiales', () {
      expect(UserModel.fromJson(fullUserJson).initials, 'MK');
      expect(
        UserModel.fromJson({...minimalUserJson, 'name': 'Pierre'}).initials,
        'P',
      );
    });

    test('traduit les rôles connus en libellés lisibles', () {
      final user = UserModel.fromJson(fullUserJson);
      expect(user.roleLabels, [
        'Administrateur de la paroisse',
        'Trésorier',
      ]);
    });

    test('copyWith efface explicitement les champs optionnels', () {
      final user = UserModel.fromJson(fullUserJson);
      final cleared = user.copyWith(clearUsername: true, clearPhone: true);

      expect(cleared.username, isNull);
      expect(cleared.phone, isNull);
      expect(cleared.email, 'marie@paroisse.cd');
    });

    test('l’égalité tient compte des listes de rôles', () {
      final a = UserModel.fromJson(fullUserJson);
      final b = userRoleOptionTestBuild(fullUserJson);
      expect(a == b, isFalse);
      expect(a == UserModel.fromJson(fullUserJson), isTrue);
    });
  });

  group('UserPage.fromJson', () {
    test('parse la pagination et les utilisateurs', () {
      final page = UserPage.fromJson({
        'data': [fullUserJson, minimalUserJson],
        'meta': {
          'current_page': 2,
          'last_page': 3,
          'total': 45,
          'per_page': 20,
        },
      });

      expect(page.users, hasLength(2));
      expect(page.currentPage, 2);
      expect(page.total, 45);
      expect(page.hasNextPage, isTrue);
    });

    test('lève une FormatException pour une structure invalide', () {
      expect(
        () => UserPage.fromJson({'data': 'x'}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('UserListParams', () {
    test('sérialise les filtres actifs uniquement', () {
      const params = UserListParams(
        search: 'Marie',
        role: 'tresorier',
        isActive: false,
        page: 2,
        perPage: 50,
      );
      final query = params.toQueryParameters();

      expect(query['search'], 'Marie');
      expect(query['role'], 'tresorier');
      expect(query['is_active'], 'false');
      expect(query['page'], 2);
      expect(query['per_page'], 50);
      expect(query['sort_by'], 'name');
      expect(query['sort_order'], 'asc');
    });

    test('omet les filtres non renseignés', () {
      const params = UserListParams();
      final query = params.toQueryParameters();

      expect(query.containsKey('search'), isFalse);
      expect(query.containsKey('role'), isFalse);
      expect(query.containsKey('is_active'), isFalse);
    });

    test('resetPage et clearXxx fonctionnent', () {
      const params = UserListParams(
        search: 'a',
        role: 'b',
        isActive: true,
        page: 4,
      );
      final reset = params
          .resetPage()
          .copyWith(clearSearch: true, clearRole: true, clearIsActive: true);

      expect(reset.page, 1);
      expect(reset.search, isNull);
      expect(reset.role, isNull);
      expect(reset.isActive, isNull);
    });
  });

  group('UserRoleOption', () {
    test('parse le catalogue des rôles', () {
      final options = UserRoleOption.listFromResponse({
        'data': [
          {
            'name': 'admin_paroisse',
            'permissions': ['users.view'],
            'assignable': true,
          },
          {
            'name': 'secretaire',
            'permissions': [],
            'assignable': false,
          },
        ],
      });

      expect(options, hasLength(2));
      expect(options.first.label, 'Administrateur de la paroisse');
      expect(options.first.assignable, isTrue);
      expect(options.last.assignable, isFalse);
    });

    test('lève une FormatException sans champ data', () {
      expect(
        () => UserRoleOption.listFromResponse({}),
        throwsA(isA<FormatException>()),
      );
    });
  });
}

/// Construit un utilisateur pour vérifier l'inégalité des listes.
UserModel userRoleOptionTestBuild(Map<String, dynamic> json) {
  final user = UserModel.fromJson(json);
  return user.copyWith(roles: const ['tresorier']);
}

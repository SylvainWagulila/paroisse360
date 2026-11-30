import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/auth/data/models/auth_session.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';

void main() {
  group('AuthUser.fromJson', () {
    test('parse un utilisateur complet', () {
      final user = AuthUser.fromJson({
        'id': 12,
        'name': 'Jean Mukendi',
        'email': 'jean@paroisse.cd',
        'is_active': true,
        'roles': ['tresorier', 'secretaire'],
        'permissions': ['contributions.view', 'members.view'],
      });

      expect(user.id, 12);
      expect(user.name, 'Jean Mukendi');
      expect(user.email, 'jean@paroisse.cd');
      expect(user.isActive, isTrue);
      expect(user.roles, ['tresorier', 'secretaire']);
      expect(user.permissions, ['contributions.view', 'members.view']);
    });

    test('accepte un email absent et filtre les listes invalides', () {
      final user = AuthUser.fromJson({
        'id': 3,
        'name': 'Anne',
        'is_active': false,
        'roles': ['admin_paroisse', 42, ''],
        'permissions': null,
      });

      expect(user.email, isNull);
      expect(user.isActive, isFalse);
      expect(user.roles, ['admin_paroisse']);
      expect(user.permissions, isEmpty);
    });

    test('rejette une charge utile incomplète', () {
      expect(
        () => AuthUser.fromJson({'name': 'Sans identifiant'}),
        throwsFormatException,
      );
      expect(() => AuthUser.fromJson({'id': 1}), throwsFormatException);
    });

    test('calcule les initiales', () {
      expect(
        const AuthUser(
          id: 1,
          name: 'Jean Pierre Mukendi',
          email: null,
          isActive: true,
          roles: [],
          permissions: [],
        ).initials,
        'JM',
      );
      expect(
        const AuthUser(
          id: 1,
          name: 'Anne',
          email: null,
          isActive: true,
          roles: [],
          permissions: [],
        ).initials,
        'A',
      );
    });

    test('traduit les rôles connus en libellés lisibles', () {
      const user = AuthUser(
        id: 1,
        name: 'Test',
        email: null,
        isActive: true,
        roles: ['admin_paroisse', 'responsable_activites', 'custom_role'],
        permissions: [],
      );

      expect(user.roleLabels, [
        'Administrateur de la paroisse',
        'Responsable des activités',
        'Custom Role',
      ]);
      expect(user.hasRole('admin_paroisse'), isTrue);
      expect(user.hasPermission('members.view'), isFalse);
    });
  });

  group('AuthSession.fromApiResponse', () {
    test('parse la réponse de connexion', () {
      final session = AuthSession.fromApiResponse({
        'success': true,
        'data': {
          'token': 'abc123',
          'token_type': 'Bearer',
          'user': {
            'id': 1,
            'name': 'Marie',
            'email': 'marie@paroisse.cd',
            'is_active': true,
            'roles': ['admin_paroisse'],
            'permissions': [],
          },
        },
      });

      expect(session.token, 'abc123');
      expect(session.tokenType, 'Bearer');
      expect(session.user.name, 'Marie');
    });

    test('utilise Bearer par défaut', () {
      final session = AuthSession.fromApiResponse({
        'data': {
          'token': 'abc123',
          'user': {'id': 1, 'name': 'Marie'},
        },
      });

      expect(session.tokenType, 'Bearer');
    });

    test('rejette une réponse sans token ou sans utilisateur', () {
      expect(
        () => AuthSession.fromApiResponse({
          'data': {'user': {}},
        }),
        throwsFormatException,
      );
      expect(
        () => AuthSession.fromApiResponse({
          'data': {'token': 'abc'},
        }),
        throwsFormatException,
      );
      expect(
        () => AuthSession.fromApiResponse({'success': true}),
        throwsFormatException,
      );
    });
  });
}

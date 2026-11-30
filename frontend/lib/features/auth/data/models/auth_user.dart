import 'package:flutter/foundation.dart';

/// Utilisateur authentifié tel que retourné par `GET /api/v1/auth/me`
/// et par la réponse de connexion.
@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isActive,
    required this.roles,
    required this.permissions,
  });

  final int id;
  final String name;
  final String? email;
  final bool isActive;
  final List<String> roles;
  final List<String> permissions;

  /// Construit l'utilisateur depuis le champ `data` d'une réponse API.
  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];

    if (id is! num || name is! String) {
      throw const FormatException('Utilisateur invalide dans la réponse API.');
    }

    final email = json['email'];

    return AuthUser(
      id: id.toInt(),
      name: name,
      email: email is String && email.isNotEmpty ? email : null,
      isActive: json['is_active'] == true,
      roles: _stringList(json['roles']),
      permissions: _stringList(json['permissions']),
    );
  }

  bool hasRole(String role) => roles.contains(role);

  bool hasPermission(String permission) => permissions.contains(permission);

  /// Initiales utilisées par l'avatar du tableau de bord provisoire.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '?';
    }

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  /// Libellés lisibles des rôles Spatie renvoyés par le backend.
  List<String> get roleLabels =>
      roles.map(_roleLabel).toList(growable: false);

  static String _roleLabel(String role) {
    return switch (role) {
      'admin_paroisse' => 'Administrateur de la paroisse',
      'tresorier' => 'Trésorier',
      'secretaire' => 'Secrétaire',
      'responsable_activites' => 'Responsable des activités',
      _ => _humanize(role),
    };
  }

  static String _humanize(String value) {
    if (value.isEmpty) {
      return value;
    }

    final words = value.split('_').where((word) => word.isNotEmpty);
    return words
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value
        .whereType<String>()
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  @override
  bool operator ==(Object other) {
    return other is AuthUser &&
        other.id == id &&
        other.name == name &&
        other.email == email &&
        other.isActive == isActive &&
        listEquals(other.roles, roles) &&
        listEquals(other.permissions, permissions);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    email,
    isActive,
    Object.hashAll(roles),
    Object.hashAll(permissions),
  );

  @override
  String toString() => 'AuthUser(id: $id, name: $name)';
}

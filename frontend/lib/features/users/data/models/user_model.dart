import 'package:flutter/foundation.dart';

/// Compte utilisateur tel que retourné par `UserResource` (Phase 11A).
///
/// Le backend ne retourne jamais le mot de passe ni son hash.
@immutable
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.isActive,
    this.username,
    this.email,
    this.phone,
    this.lastLoginAt,
    this.roles = const [],
    this.permissions = const [],
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String? username;
  final String? email;
  final String? phone;
  final bool isActive;
  final String? lastLoginAt;
  final List<String> roles;
  final List<String> permissions;
  final String? createdAt;
  final String? updatedAt;

  bool get isAdministrator => roles.contains('admin_paroisse');

  bool hasRole(String role) => roles.contains(role);

  bool hasPermission(String permission) => permissions.contains(permission);

  /// Identifiant de connexion affiché dans les listes.
  ///
  /// Le nom d'utilisateur est prioritaire, puis l'email. Le backend exige
  /// l'email à la création mais tolère un compte historique sans email.
  String get loginIdentifier {
    final candidate = username?.trim();
    if (candidate != null && candidate.isNotEmpty) {
      return candidate;
    }

    final emailValue = email?.trim();
    if (emailValue != null && emailValue.isNotEmpty) {
      return emailValue;
    }

    return 'Compte #$id';
  }

  /// Initiales utilisées par l'avatar.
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

  List<String> get roleLabels =>
      roles.map(userRoleLabel).toList(growable: false);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];

    if (id is! num || name is! String) {
      throw const FormatException(
        'Champs obligatoires de l\'utilisateur manquants ou invalides.',
      );
    }

    return UserModel(
      id: id.toInt(),
      name: name,
      username: _optionalString(json['username']),
      email: _optionalString(json['email']),
      phone: _optionalString(json['phone']),
      isActive: json['is_active'] == true,
      lastLoginAt: _optionalString(json['last_login_at']),
      roles: _stringList(json['roles']),
      permissions: _stringList(json['permissions']),
      createdAt: _optionalString(json['created_at']),
      updatedAt: _optionalString(json['updated_at']),
    );
  }

  static String? _optionalString(dynamic value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? username,
    String? email,
    String? phone,
    bool? isActive,
    String? lastLoginAt,
    List<String>? roles,
    List<String>? permissions,
    String? createdAt,
    String? updatedAt,
    bool clearUsername = false,
    bool clearEmail = false,
    bool clearPhone = false,
    bool clearLastLoginAt = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      username: clearUsername ? null : (username ?? this.username),
      email: clearEmail ? null : (email ?? this.email),
      phone: clearPhone ? null : (phone ?? this.phone),
      isActive: isActive ?? this.isActive,
      lastLoginAt: clearLastLoginAt
          ? null
          : (lastLoginAt ?? this.lastLoginAt),
      roles: roles ?? this.roles,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UserModel &&
      other.id == id &&
      other.name == name &&
      other.username == username &&
      other.email == email &&
      other.phone == phone &&
      other.isActive == isActive &&
      other.lastLoginAt == lastLoginAt &&
      listEquals(other.roles, roles) &&
      listEquals(other.permissions, permissions) &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    username,
    email,
    phone,
    isActive,
    lastLoginAt,
    Object.hashAll(roles),
    Object.hashAll(permissions),
    updatedAt,
  );

  @override
  String toString() => 'UserModel(id: $id, name: $name, isActive: $isActive)';
}

/// Libellé lisible d'un rôle Spatie retourné par le backend.
String userRoleLabel(String role) {
  return switch (role) {
    'admin_paroisse' => 'Administrateur de la paroisse',
    'tresorier' => 'Trésorier',
    'secretaire' => 'Secrétaire',
    'responsable_activites' => 'Responsable des activités',
    _ => _humanizeRole(role),
  };
}

String _humanizeRole(String value) {
  if (value.isEmpty) {
    return value;
  }

  final words = value.split('_').where((word) => word.isNotEmpty);
  return words
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join(' ');
}

/// Résultat paginé de la liste des utilisateurs.
@immutable
class UserPage {
  const UserPage({
    required this.users,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  final List<UserModel> users;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  bool get hasNextPage => currentPage < lastPage;

  factory UserPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final meta = json['meta'];

    if (data is! List || meta is! Map) {
      throw const FormatException(
        'Structure de pagination invalide dans la réponse API.',
      );
    }

    final users = data
        .whereType<Map>()
        .map((item) => UserModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);

    final currentPage = meta['current_page'];
    final lastPage = meta['last_page'];
    final total = meta['total'];
    final perPage = meta['per_page'];

    return UserPage(
      users: users,
      currentPage: currentPage is num ? currentPage.toInt() : 1,
      lastPage: lastPage is num ? lastPage.toInt() : 1,
      total: total is num ? total.toInt() : 0,
      perPage: perPage is num ? perPage.toInt() : 15,
    );
  }

  @override
  String toString() => 'UserPage(page: $currentPage/$lastPage, total: $total)';
}

/// Paramètres de la requête `GET /users`.
@immutable
class UserListParams {
  const UserListParams({
    this.search,
    this.role,
    this.isActive,
    this.sortBy = 'name',
    this.sortOrder = 'asc',
    this.page = 1,
    this.perPage = 20,
  });

  final String? search;
  final String? role;
  final bool? isActive;
  final String sortBy;
  final String sortOrder;
  final int page;
  final int perPage;

  Map<String, dynamic> toQueryParameters() {
    return {
      if (search != null && search!.isNotEmpty) 'search': search,
      if (role != null && role!.isNotEmpty) 'role': role,
      if (isActive != null) 'is_active': isActive! ? 'true' : 'false',
      'sort_by': sortBy,
      'sort_order': sortOrder,
      'page': page,
      'per_page': perPage,
    };
  }

  UserListParams copyWith({
    String? search,
    String? role,
    bool? isActive,
    String? sortBy,
    String? sortOrder,
    int? page,
    int? perPage,
    bool clearSearch = false,
    bool clearRole = false,
    bool clearIsActive = false,
  }) {
    return UserListParams(
      search: clearSearch ? null : (search ?? this.search),
      role: clearRole ? null : (role ?? this.role),
      isActive: clearIsActive ? null : (isActive ?? this.isActive),
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
    );
  }

  UserListParams atPage(int page) => copyWith(page: page);

  UserListParams resetPage() => copyWith(page: 1);

  @override
  bool operator ==(Object other) =>
      other is UserListParams &&
      other.search == search &&
      other.role == role &&
      other.isActive == isActive &&
      other.sortBy == sortBy &&
      other.sortOrder == sortOrder &&
      other.page == page &&
      other.perPage == perPage;

  @override
  int get hashCode => Object.hash(
    search,
    role,
    isActive,
    sortBy,
    sortOrder,
    page,
    perPage,
  );
}

/// Rôle du catalogue `GET /users/roles` avec l'indicateur d'attribution.
@immutable
class UserRoleOption {
  const UserRoleOption({
    required this.name,
    required this.permissions,
    required this.assignable,
  });

  final String name;
  final List<String> permissions;
  final bool assignable;

  String get label => userRoleLabel(name);

  factory UserRoleOption.fromJson(Map<String, dynamic> json) {
    final name = json['name'];

    if (name is! String || name.isEmpty) {
      throw const FormatException('Rôle invalide dans la réponse API.');
    }

    final permissionsValue = json['permissions'];
    final permissions = permissionsValue is List
        ? permissionsValue
              .whereType<String>()
              .where((item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    return UserRoleOption(
      name: name,
      permissions: permissions,
      assignable: json['assignable'] == true,
    );
  }

  static List<UserRoleOption> listFromResponse(Map<String, dynamic> body) {
    final data = body['data'];

    if (data is! List) {
      throw const FormatException(
        'Structure du catalogue des rôles invalide.',
      );
    }

    return data
        .whereType<Map>()
        .map((item) => UserRoleOption.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  @override
  bool operator ==(Object other) =>
      other is UserRoleOption &&
      other.name == name &&
      other.assignable == assignable &&
      listEquals(other.permissions, permissions);

  @override
  int get hashCode => Object.hash(name, assignable, Object.hashAll(permissions));

  @override
  String toString() => 'UserRoleOption($name, assignable: $assignable)';
}

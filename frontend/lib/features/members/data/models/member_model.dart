import 'package:flutter/foundation.dart';

/// Modèle de données d'un fidèle, tel que retourné par `MemberResource`
/// Laravel (Phase 5A).
///
/// Tous les champs optionnels du backend restent nullable ici.
@immutable
class MemberModel {
  const MemberModel({
    required this.id,
    required this.memberNumber,
    required this.lastName,
    required this.firstName,
    required this.fullName,
    required this.status,
    required this.createdAt,
    this.postName,
    this.phone,
    this.email,
    this.hasPhoto = false,
    this.photoUrl,
    this.gender,
    this.birthDate,
    this.address,
    this.registrationDate,
    this.notes,
    this.archivedAt,
    this.archivedBy,
    this.archivedByUser,
    this.groups = const [],
    this.updatedAt,
  });

  final int id;
  final String memberNumber;
  final String lastName;
  final String? postName;
  final String firstName;
  final String fullName;
  final String? phone;
  final String? email;
  final bool hasPhoto;
  final String? photoUrl;

  /// 'male' | 'female' | null
  final String? gender;
  final String? birthDate;
  final String? address;
  final String? registrationDate;
  final String? notes;
  final String status;
  final String? archivedAt;
  final int? archivedBy;
  final Map<String, dynamic>? archivedByUser;
  final List<Map<String, dynamic>> groups;
  final String? createdAt;
  final String? updatedAt;

  bool get isActive => status == 'active';
  bool get isArchived => status == 'archived';

  String get genderLabel {
    return switch (gender) {
      'male' => 'Masculin',
      'female' => 'Féminin',
      _ => 'Non renseigné',
    };
  }

  factory MemberModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final lastName = json['last_name'];
    final firstName = json['first_name'];
    final status = json['status'];

    if (id is! num || lastName is! String || firstName is! String || status is! String) {
      throw const FormatException('Champs obligatoires du fidèle manquants ou invalides.');
    }

    final fullName = json['full_name'];
    final memberNumber = json['member_number'];

    return MemberModel(
      id: id.toInt(),
      memberNumber: memberNumber is String ? memberNumber : '',
      lastName: lastName,
      postName: _optStr(json['post_name']),
      firstName: firstName,
      fullName: fullName is String && fullName.isNotEmpty ? fullName : '$lastName $firstName',
      phone: _optStr(json['phone']),
      email: _optStr(json['email']),
      hasPhoto: json['has_photo'] == true,
      photoUrl: _optStr(json['photo_url']),
      gender: _optStr(json['gender']),
      birthDate: _optStr(json['birth_date']),
      address: _optStr(json['address']),
      registrationDate: _optStr(json['registration_date']),
      notes: _optStr(json['notes']),
      status: status,
      archivedAt: _optStr(json['archived_at']),
      archivedBy: json['archived_by'] is num ? (json['archived_by'] as num).toInt() : null,
      archivedByUser: json['archived_by_user'] is Map
          ? Map<String, dynamic>.from(json['archived_by_user'] as Map)
          : null,
      groups: _parseGroups(json['groups']),
      createdAt: _optStr(json['created_at']),
      updatedAt: _optStr(json['updated_at']),
    );
  }

  static String? _optStr(dynamic value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  static List<Map<String, dynamic>> _parseGroups(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  MemberModel copyWith({
    int? id,
    String? memberNumber,
    String? lastName,
    String? postName,
    String? firstName,
    String? fullName,
    String? phone,
    String? email,
    bool? hasPhoto,
    String? photoUrl,
    bool clearPhotoUrl = false,
    String? gender,
    String? birthDate,
    String? address,
    String? registrationDate,
    String? notes,
    String? status,
    String? archivedAt,
    int? archivedBy,
    Map<String, dynamic>? archivedByUser,
    List<Map<String, dynamic>>? groups,
    String? createdAt,
    String? updatedAt,
  }) {
    return MemberModel(
      id: id ?? this.id,
      memberNumber: memberNumber ?? this.memberNumber,
      lastName: lastName ?? this.lastName,
      postName: postName ?? this.postName,
      firstName: firstName ?? this.firstName,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      hasPhoto: hasPhoto ?? this.hasPhoto,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      address: address ?? this.address,
      registrationDate: registrationDate ?? this.registrationDate,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      archivedAt: archivedAt ?? this.archivedAt,
      archivedBy: archivedBy ?? this.archivedBy,
      archivedByUser: archivedByUser ?? this.archivedByUser,
      groups: groups ?? this.groups,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MemberModel &&
      other.id == id &&
      other.status == status &&
      other.hasPhoto == hasPhoto &&
      other.photoUrl == photoUrl &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, status, hasPhoto, photoUrl, updatedAt);

  @override
  String toString() => 'MemberModel(id: $id, memberNumber: $memberNumber)';
}

/// Résultat paginé de la liste des membres, construit depuis la réponse
/// standardisée du backend Paroisse360 (`ApiResponse::paginated`).
@immutable
class MemberPage {
  const MemberPage({
    required this.members,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  final List<MemberModel> members;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  bool get hasNextPage => currentPage < lastPage;

  factory MemberPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final meta = json['meta'];

    if (data is! List || meta is! Map) {
      throw const FormatException('Structure de pagination invalide dans la réponse API.');
    }

    final members = data
        .whereType<Map>()
        .map((item) => MemberModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);

    final currentPage = meta['current_page'];
    final lastPage = meta['last_page'];
    final total = meta['total'];
    final perPage = meta['per_page'];

    return MemberPage(
      members: members,
      currentPage: currentPage is num ? currentPage.toInt() : 1,
      lastPage: lastPage is num ? lastPage.toInt() : 1,
      total: total is num ? total.toInt() : 0,
      perPage: perPage is num ? perPage.toInt() : 15,
    );
  }

  @override
  String toString() =>
      'MemberPage(page: $currentPage/$lastPage, total: $total)';
}

/// Paramètres de la requête de liste des membres.
@immutable
class MemberListParams {
  const MemberListParams({
    this.search,
    this.status = 'active',
    this.gender,
    this.groupId,
    this.sortBy = 'last_name',
    this.sortOrder = 'asc',
    this.page = 1,
    this.perPage = 20,
  });

  final String? search;
  final String status;
  final String? gender;
  final int? groupId;
  final String sortBy;
  final String sortOrder;
  final int page;
  final int perPage;

  Map<String, dynamic> toQueryParameters() {
    return {
      if (search != null && search!.isNotEmpty) 'search': search,
      'status': status,
      if (gender != null) 'gender': gender,
      if (groupId != null) 'group_id': groupId,
      'sort_by': sortBy,
      'sort_order': sortOrder,
      'page': page,
      'per_page': perPage,
    };
  }

  MemberListParams copyWith({
    String? search,
    String? status,
    String? gender,
    int? groupId,
    String? sortBy,
    String? sortOrder,
    int? page,
    int? perPage,
    bool clearSearch = false,
    bool clearGender = false,
    bool clearGroupId = false,
  }) {
    return MemberListParams(
      search: clearSearch ? null : (search ?? this.search),
      status: status ?? this.status,
      gender: clearGender ? null : (gender ?? this.gender),
      groupId: clearGroupId ? null : (groupId ?? this.groupId),
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
    );
  }

  MemberListParams atPage(int page) => copyWith(page: page);

  MemberListParams resetPage() => copyWith(page: 1);

  @override
  bool operator ==(Object other) =>
      other is MemberListParams &&
      other.search == search &&
      other.status == status &&
      other.gender == gender &&
      other.groupId == groupId &&
      other.sortBy == sortBy &&
      other.sortOrder == sortOrder &&
      other.page == page &&
      other.perPage == perPage;

  @override
  int get hashCode => Object.hash(
        search,
        status,
        gender,
        groupId,
        sortBy,
        sortOrder,
        page,
        perPage,
      );
}


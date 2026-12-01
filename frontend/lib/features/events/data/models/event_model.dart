import 'package:flutter/foundation.dart';

/// Statuts officiels d'un événement paroissial (Phase 6A).
abstract final class EventStatus {
  static const String planned = 'planned';
  static const String inProgress = 'in_progress';
  static const String finished = 'finished';
  static const String cancelled = 'cancelled';

  static const List<String> all = [
    planned,
    inProgress,
    finished,
    cancelled,
  ];

  static const List<String> nonCancelled = [
    planned,
    inProgress,
    finished,
  ];

  static String labelOf(String status) {
    return switch (status) {
      planned => 'Planifié',
      inProgress => 'En cours',
      finished => 'Terminé',
      cancelled => 'Annulé',
      _ => status,
    };
  }
}

/// Types courants d'événements paroissiaux.
abstract final class EventTypeHelper {
  static const Map<String, String> knownLabels = {
    'worship': 'Culte / Célébration',
    'meeting': 'Réunion',
    'charity': 'Charité / Entraide',
    'youth': 'Jeunesse',
    'other': 'Autre',
  };

  static List<String> get knownKeys => knownLabels.keys.toList(growable: false);

  static String labelOf(String? type) {
    if (type == null || type.trim().isEmpty) {
      return 'Non précisé';
    }
    final normalized = type.trim();
    if (knownLabels.containsKey(normalized)) {
      return knownLabels[normalized]!;
    }
    return normalized[0].toUpperCase() + normalized.substring(1);
  }
}

/// Responsable associé à un événement.
@immutable
class EventManager {
  const EventManager({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory EventManager.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! num || name is! String) {
      throw const FormatException('Responsable d\'événement invalide.');
    }
    return EventManager(id: id.toInt(), name: name);
  }

  @override
  bool operator ==(Object other) =>
      other is EventManager && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Devise cible associée à un objectif de collecte.
@immutable
class EventCurrency {
  const EventCurrency({
    required this.id,
    required this.code,
    required this.name,
    this.symbol,
  });

  final int id;
  final String code;
  final String name;
  final String? symbol;

  factory EventCurrency.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final code = json['code'];
    final name = json['name'];
    if (id is! num || code is! String || name is! String) {
      throw const FormatException('Devise d\'événement invalide.');
    }
    final symbol = json['symbol'];
    return EventCurrency(
      id: id.toInt(),
      code: code,
      name: name,
      symbol: symbol is String && symbol.isNotEmpty ? symbol : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EventCurrency && other.id == id && other.code == code;

  @override
  int get hashCode => Object.hash(id, code);
}

/// Modèle d'événement paroissial tel que retourné par `EventResource` (Phase 6A).
@immutable
class EventModel {
  const EventModel({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.status,
    this.description,
    this.type,
    this.endsAt,
    this.location,
    this.managerId,
    this.manager,
    this.collectionTarget,
    this.targetCurrencyId,
    this.targetCurrency,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String? description;
  final String? type;
  final String startsAt;
  final String? endsAt;
  final String? location;
  final int? managerId;
  final EventManager? manager;
  final String status;
  final String? collectionTarget;
  final int? targetCurrencyId;
  final EventCurrency? targetCurrency;
  final String? createdAt;
  final String? updatedAt;

  bool get isPlanned => status == EventStatus.planned;
  bool get isInProgress => status == EventStatus.inProgress;
  bool get isFinished => status == EventStatus.finished;
  bool get isCancelled => status == EventStatus.cancelled;

  /// Un événement annulé ne peut plus être modifié ni ré-annulé côté API (409).
  bool get canBeModified => !isCancelled;
  bool get canBeCancelled => !isCancelled;

  String get statusLabel => EventStatus.labelOf(status);
  String get typeLabel => EventTypeHelper.labelOf(type);

  DateTime? get startsAtDateTime => DateTime.tryParse(startsAt)?.toLocal();
  DateTime? get endsAtDateTime =>
      endsAt != null ? DateTime.tryParse(endsAt!)?.toLocal() : null;

  /// Libellé formaté de l'objectif de collecte avec devise isolée.
  String? get formattedCollectionTarget {
    if (collectionTarget == null || collectionTarget!.isEmpty) return null;
    final code = targetCurrency?.code;
    final parsed = double.tryParse(collectionTarget!);
    if (parsed == null) {
      return code != null ? '$collectionTarget $code' : collectionTarget;
    }

    final formattedNumber = _formatAmount(parsed, currencyCode: code);
    return code != null ? '$formattedNumber $code' : formattedNumber;
  }

  static String _formatAmount(double value, {String? currencyCode}) {
    final isCdf = currencyCode == 'CDF';
    final hasDecimals = (value - value.truncateToDouble()).abs() > 0.001;
    final fixed = (isCdf && !hasDecimals)
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(intPart[i]);
    }
    if (parts.length > 1) {
      buffer.write(',');
      buffer.write(parts[1]);
    }
    return buffer.toString();
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final startsAt = json['starts_at'];
    final status = json['status'];

    if (id is! num ||
        title is! String ||
        startsAt is! String ||
        status is! String) {
      throw const FormatException(
        'Champs obligatoires de l\'événement manquants ou invalides.',
      );
    }

    final managerRaw = json['manager'];
    final currencyRaw = json['target_currency'];

    return EventModel(
      id: id.toInt(),
      title: title,
      description: _optStr(json['description']),
      type: _optStr(json['type']),
      startsAt: startsAt,
      endsAt: _optStr(json['ends_at']),
      location: _optStr(json['location']),
      managerId: json['manager_id'] is num
          ? (json['manager_id'] as num).toInt()
          : null,
      manager: managerRaw is Map
          ? EventManager.fromJson(Map<String, dynamic>.from(managerRaw))
          : null,
      status: status,
      collectionTarget: json['collection_target'] != null
          ? _optStr(json['collection_target'].toString())
          : null,
      targetCurrencyId: json['target_currency_id'] is num
          ? (json['target_currency_id'] as num).toInt()
          : null,
      targetCurrency: currencyRaw is Map
          ? EventCurrency.fromJson(Map<String, dynamic>.from(currencyRaw))
          : null,
      createdAt: _optStr(json['created_at']),
      updatedAt: _optStr(json['updated_at']),
    );
  }

  static String? _optStr(dynamic value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  EventModel copyWith({
    int? id,
    String? title,
    String? description,
    String? type,
    String? startsAt,
    String? endsAt,
    String? location,
    int? managerId,
    EventManager? manager,
    String? status,
    String? collectionTarget,
    int? targetCurrencyId,
    EventCurrency? targetCurrency,
    String? createdAt,
    String? updatedAt,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      location: location ?? this.location,
      managerId: managerId ?? this.managerId,
      manager: manager ?? this.manager,
      status: status ?? this.status,
      collectionTarget: collectionTarget ?? this.collectionTarget,
      targetCurrencyId: targetCurrencyId ?? this.targetCurrencyId,
      targetCurrency: targetCurrency ?? this.targetCurrency,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EventModel &&
      other.id == id &&
      other.status == status &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, status, updatedAt);

  @override
  String toString() => 'EventModel(id: $id, title: $title, status: $status)';
}

/// Résultat paginé de la liste des événements (`ApiResponse::paginated`).
@immutable
class EventPage {
  const EventPage({
    required this.events,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  final List<EventModel> events;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  bool get hasNextPage => currentPage < lastPage;

  factory EventPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final meta = json['meta'];

    if (data is! List || meta is! Map) {
      throw const FormatException(
        'Structure de pagination invalide dans la réponse API.',
      );
    }

    final events = data
        .whereType<Map>()
        .map((item) => EventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);

    final currentPage = meta['current_page'];
    final lastPage = meta['last_page'];
    final total = meta['total'];
    final perPage = meta['per_page'];

    return EventPage(
      events: events,
      currentPage: currentPage is num ? currentPage.toInt() : 1,
      lastPage: lastPage is num ? lastPage.toInt() : 1,
      total: total is num ? total.toInt() : 0,
      perPage: perPage is num ? perPage.toInt() : 15,
    );
  }

  @override
  String toString() =>
      'EventPage(page: $currentPage/$lastPage, total: $total)';
}

/// Paramètres de requête pour `GET /api/v1/events` (conformes à `ListEventsRequest`).
@immutable
class EventListParams {
  const EventListParams({
    this.search,
    this.status,
    this.type,
    this.managerId,
    this.startDate,
    this.endDate,
    this.sortBy = 'starts_at',
    this.sortOrder = 'desc',
    this.page = 1,
    this.perPage = 15,
  });

  final String? search;
  final String? status;
  final String? type;
  final int? managerId;
  final String? startDate;
  final String? endDate;
  final String sortBy;
  final String sortOrder;
  final int page;
  final int perPage;

  bool get hasActiveFilters =>
      status != null ||
      type != null ||
      managerId != null ||
      startDate != null ||
      endDate != null ||
      sortBy != 'starts_at' ||
      sortOrder != 'desc';

  Map<String, dynamic> toQueryParameters() {
    return {
      if (search != null && search!.isNotEmpty) 'search': search,
      if (status != null && status!.isNotEmpty) 'status': status,
      if (type != null && type!.isNotEmpty) 'type': type,
      if (managerId != null) 'manager_id': managerId,
      if (startDate != null && startDate!.isNotEmpty) 'start_date': startDate,
      if (endDate != null && endDate!.isNotEmpty) 'end_date': endDate,
      'sort_by': sortBy,
      'sort_order': sortOrder,
      'page': page,
      'per_page': perPage,
    };
  }

  EventListParams copyWith({
    String? search,
    String? status,
    String? type,
    int? managerId,
    String? startDate,
    String? endDate,
    String? sortBy,
    String? sortOrder,
    int? page,
    int? perPage,
    bool clearSearch = false,
    bool clearStatus = false,
    bool clearType = false,
    bool clearManagerId = false,
    bool clearStartDate = false,
    bool clearEndDate = false,
  }) {
    return EventListParams(
      search: clearSearch ? null : (search ?? this.search),
      status: clearStatus ? null : (status ?? this.status),
      type: clearType ? null : (type ?? this.type),
      managerId: clearManagerId ? null : (managerId ?? this.managerId),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
    );
  }

  EventListParams atPage(int page) => copyWith(page: page);

  EventListParams resetPage() => copyWith(page: 1);

  @override
  bool operator ==(Object other) =>
      other is EventListParams &&
      other.search == search &&
      other.status == status &&
      other.type == type &&
      other.managerId == managerId &&
      other.startDate == startDate &&
      other.endDate == endDate &&
      other.sortBy == sortBy &&
      other.sortOrder == sortOrder &&
      other.page == page &&
      other.perPage == perPage;

  @override
  int get hashCode => Object.hash(
        search,
        status,
        type,
        managerId,
        startDate,
        endDate,
        sortBy,
        sortOrder,
        page,
        perPage,
      );
}


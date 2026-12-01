import 'package:flutter/foundation.dart';

/// Statuts officiels d'une contribution (Phase 7A).
abstract final class ContributionStatus {
  static const String active = 'active';
  static const String cancelled = 'cancelled';

  static const List<String> all = [active, cancelled];

  static String labelOf(String status) {
    return switch (status) {
      active => 'Active',
      cancelled => 'Annulée',
      _ => status,
    };
  }
}

/// Modes de réception officiels d'une contribution (Phase 7A).
abstract final class ContributionPaymentMethod {
  static const String cash = 'cash';
  static const String mobileMoney = 'mobile_money';
  static const String bankTransfer = 'bank_transfer';
  static const String other = 'other';

  static const List<String> all = [
    cash,
    mobileMoney,
    bankTransfer,
    other,
  ];

  static String labelOf(String method) {
    return switch (method) {
      cash => 'Espèces',
      mobileMoney => 'Mobile Money',
      bankTransfer => 'Virement bancaire',
      other => 'Autre',
      _ => method,
    };
  }
}

/// Utilitaires de validation et de formatage financier sans arithmétique flottante.
///
/// Les montants sont conservés et manipulés sous forme de chaînes décimales
/// exactes (`^\d{1,13}(\.\d{1,2})?$`) afin d'éviter toute erreur d'arrondi.
abstract final class ContributionAmountFormatter {
  static final RegExp _apiAmountRegex = RegExp(r'^\d{1,13}(\.\d{1,2})?$');

  /// Normalise une saisie utilisateur (espaces supprimés, virgule -> point).
  ///
  /// Retourne `null` si le format ne correspond pas à `^\d{1,13}(\.\d{1,2})?$`
  /// ou si le montant n'est pas strictement supérieur à zéro.
  static String? normalizeInput(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll(' ', '')
        .replaceAll('\u00A0', '')
        .replaceAll(',', '.');

    if (!_apiAmountRegex.hasMatch(cleaned)) {
      return null;
    }

    if (!_isStrictlyPositive(cleaned)) {
      return null;
    }

    return cleaned;
  }

  /// Valide une saisie de montant et retourne un message d'erreur en français.
  static String? validateInput(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Le montant est requis.';
    }

    final cleaned = raw
        .trim()
        .replaceAll(' ', '')
        .replaceAll('\u00A0', '')
        .replaceAll(',', '.');

    if (!_apiAmountRegex.hasMatch(cleaned)) {
      return 'Montant invalide (ex. 150 ou 150,50 ; max 2 décimales).';
    }

    if (!_isStrictlyPositive(cleaned)) {
      return 'Le montant doit être strictement supérieur à 0.';
    }

    return null;
  }

  static bool _isStrictlyPositive(String normalized) {
    final parts = normalized.split('.');
    final intPart = BigInt.tryParse(parts[0]) ?? BigInt.zero;
    final fracPart =
        parts.length > 1 ? (int.tryParse(parts[1].padRight(2, '0')) ?? 0) : 0;
    return intPart > BigInt.zero || fracPart > 0;
  }

  /// Formate un montant décimal exact pour l'affichage avec sa devise.
  ///
  /// - Aucune conversion ni arrondi flottant.
  /// - Séparateur de milliers par espace insécable.
  /// - `CDF` : supprime `,00` si nul ; conserve les décimales sinon.
  /// - Autres devises (`USD`, etc.) : affiche toujours 2 décimales.
  static String formatDisplay(
    String rawAmount, {
    String? currencyCode,
  }) {
    final cleaned = rawAmount.trim().replaceAll(',', '.');
    final parts = cleaned.split('.');
    final intDigits = parts[0].isEmpty ? '0' : parts[0];
    final rawFrac = parts.length > 1 ? parts[1] : '';
    final paddedFrac = rawFrac.padRight(2, '0').substring(0, 2);

    final formattedInt = _groupThousands(intDigits);
    final code = currencyCode?.trim().toUpperCase();
    final isCdf = code == 'CDF';

    final numberPart = (isCdf && paddedFrac == '00')
        ? formattedInt
        : '$formattedInt,$paddedFrac';

    if (code != null && code.isNotEmpty) {
      return '$numberPart $code';
    }
    return numberPart;
  }

  static String _groupThousands(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('\u00A0');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

/// Fidèle associé à une contribution (facultatif — une contribution peut être anonyme).
@immutable
class ContributionMember {
  const ContributionMember({
    required this.id,
    required this.memberNumber,
    required this.fullName,
    required this.status,
  });

  final int id;
  final String memberNumber;
  final String fullName;
  final String status;

  factory ContributionMember.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! num) {
      throw const FormatException('Membre de contribution invalide.');
    }
    final memberNumber = json['member_number'];
    final fullName = json['full_name'];
    final status = json['status'];
    return ContributionMember(
      id: id.toInt(),
      memberNumber: memberNumber is String ? memberNumber : '',
      fullName: fullName is String && fullName.isNotEmpty
          ? fullName
          : 'Fidèle #$id',
      status: status is String ? status : 'active',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ContributionMember && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Catégorie d'une contribution (`ContributionCategorySeeder`).
@immutable
class ContributionCategory {
  const ContributionCategory({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  /// Catégories seedées par défaut dans `ContributionCategorySeeder`.
  ///
  /// Utilisé tant que l'endpoint `/api/v1/contribution-categories` n'est pas
  /// exposé par le backend.
  static const List<ContributionCategory> seededDefaults = [
    ContributionCategory(id: 1, name: 'Dîme', slug: 'tithe'),
    ContributionCategory(
      id: 2,
      name: 'Offrande ordinaire',
      slug: 'ordinary_offering',
    ),
    ContributionCategory(
      id: 3,
      name: 'Offrande spéciale',
      slug: 'special_offering',
    ),
    ContributionCategory(id: 4, name: 'Don', slug: 'donation'),
    ContributionCategory(
      id: 5,
      name: 'Contribution événement',
      slug: 'event_contribution',
    ),
    ContributionCategory(id: 6, name: 'Autre', slug: 'other'),
  ];

  factory ContributionCategory.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! num || name is! String) {
      throw const FormatException('Catégorie de contribution invalide.');
    }
    final slug = json['slug'];
    return ContributionCategory(
      id: id.toInt(),
      name: name,
      slug: slug is String ? slug : '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ContributionCategory && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Événement associé à une contribution (facultatif).
@immutable
class ContributionEvent {
  const ContributionEvent({
    required this.id,
    required this.title,
    required this.status,
  });

  final int id;
  final String title;
  final String status;

  factory ContributionEvent.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    if (id is! num || title is! String) {
      throw const FormatException('Événement de contribution invalide.');
    }
    final status = json['status'];
    return ContributionEvent(
      id: id.toInt(),
      title: title,
      status: status is String ? status : 'planned',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ContributionEvent && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Devise d'une contribution (`CurrencySeeder`).
@immutable
class ContributionCurrency {
  const ContributionCurrency({
    required this.id,
    required this.code,
    required this.name,
    this.symbol,
  });

  final int id;
  final String code;
  final String name;
  final String? symbol;

  static const List<ContributionCurrency> seededDefaults = [
    ContributionCurrency(
      id: 1,
      code: 'USD',
      name: 'Dollar américain',
      symbol: r'$',
    ),
    ContributionCurrency(
      id: 2,
      code: 'CDF',
      name: 'Franc congolais',
      symbol: 'FC',
    ),
  ];

  factory ContributionCurrency.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final code = json['code'];
    final name = json['name'];
    if (id is! num || code is! String || name is! String) {
      throw const FormatException('Devise de contribution invalide.');
    }
    final symbol = json['symbol'];
    return ContributionCurrency(
      id: id.toInt(),
      code: code,
      name: name,
      symbol: symbol is String && symbol.isNotEmpty ? symbol : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ContributionCurrency && other.id == id && other.code == code;

  @override
  int get hashCode => Object.hash(id, code);
}

/// Utilisateur ayant enregistré ou annulé une contribution.
@immutable
class ContributionUser {
  const ContributionUser({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory ContributionUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! num || name is! String) {
      throw const FormatException('Utilisateur de contribution invalide.');
    }
    return ContributionUser(id: id.toInt(), name: name);
  }

  @override
  bool operator ==(Object other) => other is ContributionUser && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Modèle de contribution tel que retourné par `ContributionResource` (Phase 7A).
@immutable
class ContributionModel {
  const ContributionModel({
    required this.id,
    required this.reference,
    required this.categoryId,
    required this.currencyId,
    required this.amount,
    required this.contributedAt,
    required this.paymentMethod,
    required this.status,
    this.memberId,
    this.member,
    this.category,
    this.eventId,
    this.event,
    this.currency,
    this.notes,
    this.recordedBy,
    this.recordedByUser,
    this.cancelledAt,
    this.cancelledBy,
    this.cancelledByUser,
    this.cancellationReason,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String reference;
  final int? memberId;
  final ContributionMember? member;
  final int categoryId;
  final ContributionCategory? category;
  final int? eventId;
  final ContributionEvent? event;
  final int currencyId;
  final ContributionCurrency? currency;

  /// Montant exact sous forme de chaîne décimale (jamais de flottant).
  final String amount;
  final String contributedAt;
  final String paymentMethod;
  final String? notes;
  final int? recordedBy;
  final ContributionUser? recordedByUser;
  final String status;
  final String? cancelledAt;
  final int? cancelledBy;
  final ContributionUser? cancelledByUser;
  final String? cancellationReason;
  final String? createdAt;
  final String? updatedAt;

  bool get isActive => status == ContributionStatus.active;
  bool get isCancelled => status == ContributionStatus.cancelled;
  bool get canBeModified => isActive;
  bool get canBeCancelled => isActive;
  bool get isAnonymous => memberId == null && member == null;

  String get statusLabel => ContributionStatus.labelOf(status);
  String get paymentMethodLabel =>
      ContributionPaymentMethod.labelOf(paymentMethod);
  String get categoryName => category?.name ?? 'Catégorie #$categoryId';
  String get currencyCode => currency?.code ?? '';

  String get formattedAmount => ContributionAmountFormatter.formatDisplay(
    amount,
    currencyCode: currency?.code,
  );

  String get memberDisplayName {
    if (member != null) return member!.fullName;
    if (memberId != null) return 'Fidèle #$memberId';
    return 'Contribution anonyme';
  }

  DateTime? get contributedAtDateTime =>
      DateTime.tryParse(contributedAt)?.toLocal();

  DateTime? get cancelledAtDateTime =>
      cancelledAt != null ? DateTime.tryParse(cancelledAt!)?.toLocal() : null;

  factory ContributionModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final reference = json['reference'];
    final categoryId = json['category_id'];
    final currencyId = json['currency_id'];
    final amountRaw = json['amount'];
    final contributedAt = json['contributed_at'];
    final paymentMethod = json['payment_method'];
    final status = json['status'];

    if (id is! num ||
        reference is! String ||
        categoryId is! num ||
        currencyId is! num ||
        amountRaw == null ||
        contributedAt is! String ||
        paymentMethod is! String ||
        status is! String) {
      throw const FormatException(
        'Champs obligatoires de la contribution manquants ou invalides.',
      );
    }

    final memberRaw = json['member'];
    final categoryRaw = json['category'];
    final eventRaw = json['event'];
    final currencyRaw = json['currency'];
    final recordedByRaw = json['recorded_by_user'];
    final cancelledByRaw = json['cancelled_by_user'];

    return ContributionModel(
      id: id.toInt(),
      reference: reference,
      memberId: json['member_id'] is num
          ? (json['member_id'] as num).toInt()
          : null,
      member: memberRaw is Map
          ? ContributionMember.fromJson(Map<String, dynamic>.from(memberRaw))
          : null,
      categoryId: categoryId.toInt(),
      category: categoryRaw is Map
          ? ContributionCategory.fromJson(
              Map<String, dynamic>.from(categoryRaw),
            )
          : null,
      eventId: json['event_id'] is num
          ? (json['event_id'] as num).toInt()
          : null,
      event: eventRaw is Map
          ? ContributionEvent.fromJson(Map<String, dynamic>.from(eventRaw))
          : null,
      currencyId: currencyId.toInt(),
      currency: currencyRaw is Map
          ? ContributionCurrency.fromJson(
              Map<String, dynamic>.from(currencyRaw),
            )
          : null,
      amount: amountRaw.toString(),
      contributedAt: contributedAt,
      paymentMethod: paymentMethod,
      notes: _optStr(json['notes']),
      recordedBy: json['recorded_by'] is num
          ? (json['recorded_by'] as num).toInt()
          : null,
      recordedByUser: recordedByRaw is Map
          ? ContributionUser.fromJson(Map<String, dynamic>.from(recordedByRaw))
          : null,
      status: status,
      cancelledAt: _optStr(json['cancelled_at']),
      cancelledBy: json['cancelled_by'] is num
          ? (json['cancelled_by'] as num).toInt()
          : null,
      cancelledByUser: cancelledByRaw is Map
          ? ContributionUser.fromJson(Map<String, dynamic>.from(cancelledByRaw))
          : null,
      cancellationReason: _optStr(json['cancellation_reason']),
      createdAt: _optStr(json['created_at']),
      updatedAt: _optStr(json['updated_at']),
    );
  }

  static String? _optStr(dynamic value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }
}

/// Paramètres de requête pour `GET /api/v1/contributions`.
@immutable
class ContributionListParams {
  const ContributionListParams({
    this.search,
    this.categoryId,
    this.memberId,
    this.eventId,
    this.paymentMethod,
    this.currencyCode,
    this.status,
    this.startDate,
    this.endDate,
    this.page = 1,
    this.perPage = 15,
    this.sortBy = 'contributed_at',
    this.sortOrder = 'desc',
  });

  final String? search;
  final int? categoryId;
  final int? memberId;
  final int? eventId;
  final String? paymentMethod;
  final String? currencyCode;
  final String? status;
  final String? startDate;
  final String? endDate;
  final int page;
  final int perPage;
  final String sortBy;
  final String sortOrder;

  bool get hasActiveFilters =>
      status != null ||
      categoryId != null ||
      memberId != null ||
      eventId != null ||
      paymentMethod != null ||
      currencyCode != null ||
      startDate != null ||
      endDate != null ||
      sortBy != 'contributed_at' ||
      sortOrder != 'desc';

  ContributionListParams resetPage() => copyWith(page: 1);

  ContributionListParams atPage(int newPage) => copyWith(page: newPage);

  Map<String, dynamic> toQueryParameters() {
    return <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_order': sortOrder,
      if (search != null && search!.trim().isNotEmpty) 'search': search!.trim(),
      if (categoryId != null) 'category_id': categoryId,
      if (memberId != null) 'member_id': memberId,
      if (eventId != null) 'event_id': eventId,
      if (paymentMethod != null && paymentMethod!.isNotEmpty)
        'payment_method': paymentMethod,
      if (currencyCode != null && currencyCode!.isNotEmpty)
        'currency_code': currencyCode,
      if (status != null && status!.isNotEmpty) 'status': status,
      if (startDate != null && startDate!.isNotEmpty) 'start_date': startDate,
      if (endDate != null && endDate!.isNotEmpty) 'end_date': endDate,
    };
  }

  ContributionListParams copyWith({
    String? search,
    bool clearSearch = false,
    int? categoryId,
    bool clearCategoryId = false,
    int? memberId,
    bool clearMemberId = false,
    int? eventId,
    bool clearEventId = false,
    String? paymentMethod,
    bool clearPaymentMethod = false,
    String? currencyCode,
    bool clearCurrencyCode = false,
    String? status,
    bool clearStatus = false,
    String? startDate,
    bool clearStartDate = false,
    String? endDate,
    bool clearEndDate = false,
    int? page,
    int? perPage,
    String? sortBy,
    String? sortOrder,
  }) {
    return ContributionListParams(
      search: clearSearch ? null : (search ?? this.search),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      memberId: clearMemberId ? null : (memberId ?? this.memberId),
      eventId: clearEventId ? null : (eventId ?? this.eventId),
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      currencyCode:
          clearCurrencyCode ? null : (currencyCode ?? this.currencyCode),
      status: clearStatus ? null : (status ?? this.status),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ContributionListParams &&
      other.search == search &&
      other.categoryId == categoryId &&
      other.memberId == memberId &&
      other.eventId == eventId &&
      other.paymentMethod == paymentMethod &&
      other.currencyCode == currencyCode &&
      other.status == status &&
      other.startDate == startDate &&
      other.endDate == endDate &&
      other.page == page &&
      other.perPage == perPage &&
      other.sortBy == sortBy &&
      other.sortOrder == sortOrder;

  @override
  int get hashCode => Object.hash(
    search,
    categoryId,
    memberId,
    eventId,
    paymentMethod,
    currencyCode,
    status,
    startDate,
    endDate,
    page,
    perPage,
    sortBy,
    sortOrder,
  );
}

/// Page paginée de contributions telle que retournée par `ApiResponse::paginated`.
@immutable
class ContributionPage {
  const ContributionPage({
    required this.contributions,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<ContributionModel> contributions;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasNextPage => currentPage < lastPage;

  factory ContributionPage.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final rawMeta = json['meta'];
    if (rawData is! List || rawMeta is! Map) {
      throw const FormatException('Structure de pagination invalide.');
    }
    final meta = Map<String, dynamic>.from(rawMeta);
    final contributions = rawData
        .whereType<Map>()
        .map(
          (item) => ContributionModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);

    return ContributionPage(
      contributions: contributions,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      perPage: (meta['per_page'] as num?)?.toInt() ?? 15,
      total: (meta['total'] as num?)?.toInt() ?? contributions.length,
    );
  }
}


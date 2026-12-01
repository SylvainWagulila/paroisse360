import 'package:flutter/foundation.dart';

/// Statuts officiels d'une dépense (Phase 8A).
abstract final class ExpenseStatus {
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

/// Modes de paiement officiels d'une dépense (Phase 8A).
abstract final class ExpensePaymentMethod {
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
abstract final class ExpenseAmountFormatter {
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

/// Catégorie d'une dépense (`ExpenseCategorySeeder`).
@immutable
class ExpenseCategory {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  /// Catégories de référence seedées par `ExpenseCategorySeeder`.
  ///
  /// Complétées dynamiquement par les catégories retournées dans les réponses
  /// de `/api/v1/expenses`.
  static const List<ExpenseCategory> seededDefaults = [
    ExpenseCategory(id: 1, name: 'Fonctionnement', slug: 'operations'),
    ExpenseCategory(id: 2, name: 'Eau et électricité', slug: 'utilities'),
    ExpenseCategory(id: 3, name: 'Entretien', slug: 'maintenance'),
    ExpenseCategory(id: 4, name: 'Activités et événements', slug: 'events'),
    ExpenseCategory(id: 5, name: 'Transport', slug: 'transport'),
    ExpenseCategory(id: 6, name: 'Matériel', slug: 'equipment'),
    ExpenseCategory(id: 7, name: 'Autre', slug: 'other'),
  ];

  factory ExpenseCategory.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! num || name is! String) {
      throw const FormatException('Catégorie de dépense invalide.');
    }
    final slug = json['slug'];
    return ExpenseCategory(
      id: id.toInt(),
      name: name,
      slug: slug is String ? slug : '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ExpenseCategory && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Événement associé à une dépense (facultatif).
@immutable
class ExpenseEvent {
  const ExpenseEvent({
    required this.id,
    required this.title,
    required this.status,
  });

  final int id;
  final String title;
  final String status;

  factory ExpenseEvent.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    if (id is! num || title is! String) {
      throw const FormatException('Événement de dépense invalide.');
    }
    final status = json['status'];
    return ExpenseEvent(
      id: id.toInt(),
      title: title,
      status: status is String ? status : 'planned',
    );
  }

  @override
  bool operator ==(Object other) => other is ExpenseEvent && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Devise d'une dépense (`CurrencySeeder`).
@immutable
class ExpenseCurrency {
  const ExpenseCurrency({
    required this.id,
    required this.code,
    required this.name,
    this.symbol,
  });

  final int id;
  final String code;
  final String name;
  final String? symbol;

  static const List<ExpenseCurrency> seededDefaults = [
    ExpenseCurrency(
      id: 1,
      code: 'USD',
      name: 'Dollar américain',
      symbol: r'$',
    ),
    ExpenseCurrency(
      id: 2,
      code: 'CDF',
      name: 'Franc congolais',
      symbol: 'FC',
    ),
  ];

  factory ExpenseCurrency.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final code = json['code'];
    final name = json['name'];
    if (id is! num || code is! String || name is! String) {
      throw const FormatException('Devise de dépense invalide.');
    }
    final symbol = json['symbol'];
    return ExpenseCurrency(
      id: id.toInt(),
      code: code,
      name: name,
      symbol: symbol is String && symbol.isNotEmpty ? symbol : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ExpenseCurrency && other.id == id && other.code == code;

  @override
  int get hashCode => Object.hash(id, code);
}

/// Utilisateur ayant enregistré ou annulé une dépense.
@immutable
class ExpenseUser {
  const ExpenseUser({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory ExpenseUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! num || name is! String) {
      throw const FormatException('Utilisateur de dépense invalide.');
    }
    return ExpenseUser(id: id.toInt(), name: name);
  }

  @override
  bool operator ==(Object other) => other is ExpenseUser && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Modèle de dépense tel que retourné par `ExpenseResource` (Phase 8A).
@immutable
class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.reference,
    required this.label,
    required this.categoryId,
    required this.currencyId,
    required this.amount,
    required this.spentAt,
    required this.paymentMethod,
    required this.status,
    this.category,
    this.eventId,
    this.event,
    this.currency,
    this.description,
    this.receiptPath,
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
  final String label;
  final int categoryId;
  final ExpenseCategory? category;
  final int? eventId;
  final ExpenseEvent? event;
  final int currencyId;
  final ExpenseCurrency? currency;

  /// Montant exact sous forme de chaîne décimale (jamais de flottant).
  final String amount;
  final String spentAt;
  final String paymentMethod;
  final String? description;
  final String? receiptPath;
  final int? recordedBy;
  final ExpenseUser? recordedByUser;
  final String status;
  final String? cancelledAt;
  final int? cancelledBy;
  final ExpenseUser? cancelledByUser;
  final String? cancellationReason;
  final String? createdAt;
  final String? updatedAt;

  bool get isActive => status == ExpenseStatus.active;
  bool get isCancelled => status == ExpenseStatus.cancelled;
  bool get canBeModified => isActive;
  bool get canBeCancelled => isActive;

  String get statusLabel => ExpenseStatus.labelOf(status);
  String get paymentMethodLabel => ExpensePaymentMethod.labelOf(paymentMethod);
  String get categoryName => category?.name ?? 'Catégorie #$categoryId';
  String get currencyCode => currency?.code ?? '';

  String get formattedAmount => ExpenseAmountFormatter.formatDisplay(
    amount,
    currencyCode: currency?.code,
  );

  DateTime? get spentAtDateTime => DateTime.tryParse(spentAt)?.toLocal();

  DateTime? get cancelledAtDateTime =>
      cancelledAt != null ? DateTime.tryParse(cancelledAt!)?.toLocal() : null;

  DateTime? get createdAtDateTime =>
      createdAt != null ? DateTime.tryParse(createdAt!)?.toLocal() : null;

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final reference = json['reference'];
    final label = json['label'];
    final categoryId = json['category_id'];
    final currencyId = json['currency_id'];
    final rawAmount = json['amount'];
    final spentAt = json['spent_at'];
    final paymentMethod = json['payment_method'];
    final status = json['status'];

    if (id is! num ||
        reference is! String ||
        label is! String ||
        categoryId is! num ||
        currencyId is! num ||
        rawAmount == null ||
        spentAt is! String ||
        paymentMethod is! String ||
        status is! String) {
      throw const FormatException('Données de dépense invalides.');
    }

    final amountStr = rawAmount is String ? rawAmount : rawAmount.toString();

    return ExpenseModel(
      id: id.toInt(),
      reference: reference,
      label: label,
      categoryId: categoryId.toInt(),
      category: json['category'] is Map
          ? ExpenseCategory.fromJson(
              Map<String, dynamic>.from(json['category'] as Map),
            )
          : null,
      eventId: (json['event_id'] as num?)?.toInt(),
      event: json['event'] is Map
          ? ExpenseEvent.fromJson(
              Map<String, dynamic>.from(json['event'] as Map),
            )
          : null,
      currencyId: currencyId.toInt(),
      currency: json['currency'] is Map
          ? ExpenseCurrency.fromJson(
              Map<String, dynamic>.from(json['currency'] as Map),
            )
          : null,
      amount: amountStr,
      spentAt: spentAt,
      paymentMethod: paymentMethod,
      description: json['description'] as String?,
      receiptPath: json['receipt_path'] as String?,
      recordedBy: (json['recorded_by'] as num?)?.toInt(),
      recordedByUser: json['recorded_by_user'] is Map
          ? ExpenseUser.fromJson(
              Map<String, dynamic>.from(json['recorded_by_user'] as Map),
            )
          : null,
      status: status,
      cancelledAt: json['cancelled_at'] as String?,
      cancelledBy: (json['cancelled_by'] as num?)?.toInt(),
      cancelledByUser: json['cancelled_by_user'] is Map
          ? ExpenseUser.fromJson(
              Map<String, dynamic>.from(json['cancelled_by_user'] as Map),
            )
          : null,
      cancellationReason: json['cancellation_reason'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ExpenseModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Paramètres de requête pour `GET /api/v1/expenses` (`ListExpensesRequest`).
@immutable
class ExpenseListParams {
  const ExpenseListParams({
    this.search,
    this.status,
    this.categoryId,
    this.eventId,
    this.paymentMethod,
    this.currencyCode,
    this.startDate,
    this.endDate,
    this.page = 1,
    this.perPage = 15,
    this.sortBy = 'spent_at',
    this.sortOrder = 'desc',
  });

  final String? search;
  final String? status;
  final int? categoryId;
  final int? eventId;
  final String? paymentMethod;
  final String? currencyCode;
  final String? startDate;
  final String? endDate;
  final int page;
  final int perPage;
  final String sortBy;
  final String sortOrder;

  bool get hasActiveFilters =>
      status != null ||
      categoryId != null ||
      eventId != null ||
      paymentMethod != null ||
      currencyCode != null ||
      startDate != null ||
      endDate != null ||
      sortBy != 'spent_at' ||
      sortOrder != 'desc';

  int get activeFilterCount {
    var count = 0;
    if (status != null) count++;
    if (categoryId != null) count++;
    if (eventId != null) count++;
    if (paymentMethod != null) count++;
    if (currencyCode != null) count++;
    if (startDate != null || endDate != null) count++;
    if (sortBy != 'spent_at' || sortOrder != 'desc') count++;
    return count;
  }

  Map<String, dynamic> toQueryParameters() {
    return {
      if (search != null && search!.trim().isNotEmpty) 'search': search!.trim(),
      if (status != null) 'status': status,
      if (categoryId != null) 'category_id': categoryId,
      if (eventId != null) 'event_id': eventId,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_order': sortOrder,
    };
  }

  ExpenseListParams copyWith({
    String? search,
    bool clearSearch = false,
    String? status,
    bool clearStatus = false,
    int? categoryId,
    bool clearCategoryId = false,
    int? eventId,
    bool clearEventId = false,
    String? paymentMethod,
    bool clearPaymentMethod = false,
    String? currencyCode,
    bool clearCurrencyCode = false,
    String? startDate,
    bool clearStartDate = false,
    String? endDate,
    bool clearEndDate = false,
    int? page,
    int? perPage,
    String? sortBy,
    String? sortOrder,
  }) {
    return ExpenseListParams(
      search: clearSearch ? null : (search ?? this.search),
      status: clearStatus ? null : (status ?? this.status),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      eventId: clearEventId ? null : (eventId ?? this.eventId),
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      currencyCode:
          clearCurrencyCode ? null : (currencyCode ?? this.currencyCode),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  ExpenseListParams resetPage() => copyWith(page: 1);

  ExpenseListParams atPage(int targetPage) => copyWith(page: targetPage);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpenseListParams &&
        other.search == search &&
        other.status == status &&
        other.categoryId == categoryId &&
        other.eventId == eventId &&
        other.paymentMethod == paymentMethod &&
        other.currencyCode == currencyCode &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.page == page &&
        other.perPage == perPage &&
        other.sortBy == sortBy &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(
    search,
    status,
    categoryId,
    eventId,
    paymentMethod,
    currencyCode,
    startDate,
    endDate,
    page,
    perPage,
    sortBy,
    sortOrder,
  );
}

/// Page paginée retournée par `ApiResponse::paginated`.
@immutable
class ExpensePage {
  const ExpensePage({
    required this.expenses,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<ExpenseModel> expenses;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasNextPage => currentPage < lastPage;

  factory ExpensePage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final meta = json['meta'];
    if (data is! List || meta is! Map) {
      throw const FormatException('Réponse paginée des dépenses invalide.');
    }

    final expenses = data
        .whereType<Map>()
        .map((e) => ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);

    return ExpensePage(
      expenses: expenses,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      perPage: (meta['per_page'] as num?)?.toInt() ?? 15,
      total: (meta['total'] as num?)?.toInt() ?? expenses.length,
    );
  }
}


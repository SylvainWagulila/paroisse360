import 'package:flutter/foundation.dart';

/// Paramètres de génération du rapport financier PDF (Phase 10A).
///
/// Contrat réel de `GET /api/v1/reports/financial/pdf` :
/// - `start_date` et `end_date` obligatoires au format `Y-m-d` ;
/// - période maximale de 366 jours, bornes incluses ;
/// - `currency_code` optionnel (3 caractères, insensible à la casse) ;
/// - `include_details` optionnel (`true` / `false`).
@immutable
class FinancialReportRequest {
  const FinancialReportRequest({
    required this.startDate,
    required this.endDate,
    this.currencyCode,
    this.includeDetails = false,
  });

  /// Période maximale acceptée par le backend (`ReportPeriod::MAX_DAYS`).
  static const int maxDays = 366;

  final DateTime startDate;
  final DateTime endDate;
  final String? currencyCode;
  final bool includeDetails;

  DateTime get normalizedStartDate => _dateOnly(startDate);

  DateTime get normalizedEndDate => _dateOnly(endDate);

  String? get normalizedCurrencyCode {
    final code = currencyCode?.trim().toUpperCase();
    return code == null || code.isEmpty ? null : code;
  }

  /// Nombre de jours calendaires couverts (bornes incluses).
  int get days {
    final validation = validationMessage;
    if (validation != null) return 0;
    return normalizedEndDate.difference(normalizedStartDate).inDays + 1;
  }

  /// Valide la période côté Flutter. Le backend reste la source de vérité.
  String? get validationMessage => validatePeriod(startDate, endDate);

  bool get isValid => validationMessage == null;

  /// Paramètres envoyés à l'API, sans aucun paramètre non supporté.
  Map<String, String> toQueryParameters() {
    final params = <String, String>{
      'start_date': formatApiDate(normalizedStartDate),
      'end_date': formatApiDate(normalizedEndDate),
      'include_details': includeDetails ? 'true' : 'false',
    };

    final code = normalizedCurrencyCode;
    if (code != null) {
      params['currency_code'] = code;
    }

    return params;
  }

  /// Nom de repli si le backend n'expose pas `Content-Disposition`.
  String get expectedFileName {
    final parts = [
      'rapport-financier',
      formatApiDate(normalizedStartDate),
      formatApiDate(normalizedEndDate),
    ];
    final code = normalizedCurrencyCode;
    if (code != null) {
      parts.add(code);
    }
    return '${parts.join('_')}.pdf';
  }

  String get periodLabel =>
      '${FinancialReportDateFormatter.longDate(normalizedStartDate)} — '
      '${FinancialReportDateFormatter.longDate(normalizedEndDate)}';

  FinancialReportRequest copyWith({
    DateTime? startDate,
    DateTime? endDate,
    String? currencyCode,
    bool clearCurrencyCode = false,
    bool? includeDetails,
  }) {
    return FinancialReportRequest(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      currencyCode: clearCurrencyCode
          ? null
          : (currencyCode ?? this.currencyCode),
      includeDetails: includeDetails ?? this.includeDetails,
    );
  }

  static String? validatePeriod(DateTime startDate, DateTime endDate) {
    final start = _dateOnly(startDate);
    final end = _dateOnly(endDate);

    if (end.isBefore(start)) {
      return 'La date de fin doit être postérieure ou égale à la date de début.';
    }

    final days = end.difference(start).inDays + 1;
    if (days > maxDays) {
      return 'La période du rapport ne peut pas dépasser $maxDays jours.';
    }

    return null;
  }

  static String formatApiDate(DateTime date) {
    final value = _dateOnly(date);
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  @override
  bool operator ==(Object other) {
    return other is FinancialReportRequest &&
        other.normalizedStartDate == normalizedStartDate &&
        other.normalizedEndDate == normalizedEndDate &&
        other.normalizedCurrencyCode == normalizedCurrencyCode &&
        other.includeDetails == includeDetails;
  }

  @override
  int get hashCode => Object.hash(
    normalizedStartDate,
    normalizedEndDate,
    normalizedCurrencyCode,
    includeDetails,
  );

  @override
  String toString() =>
      'FinancialReportRequest($periodLabel, currency: $normalizedCurrencyCode, '
      'details: $includeDetails)';
}

/// Périodes rapides proposées par l'écran Flutter.
///
/// Elles ne sont pas envoyées à l'API : seules les dates calculées le sont.
enum FinancialReportPeriodPreset {
  currentMonth,
  previousMonth,
  currentYear;

  String get label => switch (this) {
    FinancialReportPeriodPreset.currentMonth => 'Ce mois',
    FinancialReportPeriodPreset.previousMonth => 'Mois préc.',
    FinancialReportPeriodPreset.currentYear => 'Cette année',
  };

  ({DateTime start, DateTime end}) range(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);

    return switch (this) {
      FinancialReportPeriodPreset.currentMonth => (
        start: DateTime(today.year, today.month, 1),
        end: DateTime(today.year, today.month + 1, 0),
      ),
      FinancialReportPeriodPreset.previousMonth => (
        start: DateTime(today.year, today.month - 1, 1),
        end: DateTime(today.year, today.month, 0),
      ),
      FinancialReportPeriodPreset.currentYear => (
        start: DateTime(today.year, 1, 1),
        end: DateTime(today.year, 12, 31),
      ),
    };
  }
}

/// Option de devise du rapport.
///
/// `all` correspond à l'absence de `currency_code` : le backend produit alors
/// une section indépendante par devise, sans conversion ni total inter-devises.
@immutable
class FinancialReportCurrencyOption {
  const FinancialReportCurrencyOption({
    required this.code,
    required this.label,
  });

  final String? code;
  final String label;

  bool get isAll => code == null;

  static const FinancialReportCurrencyOption all =
      FinancialReportCurrencyOption(code: null, label: 'Toutes les devises');

  static const FinancialReportCurrencyOption usd =
      FinancialReportCurrencyOption(
        code: 'USD',
        label: 'Dollar américain (USD)',
      );

  static const FinancialReportCurrencyOption cdf =
      FinancialReportCurrencyOption(
        code: 'CDF',
        label: 'Franc congolais (CDF)',
      );

  /// Devises seedées officiellement dans le backend, comme pour les modules
  /// Contributions et Dépenses. L'option « Toutes les devises » reste le moyen
  /// de couvrir toute autre devise présente en base.
  static const List<FinancialReportCurrencyOption> seededDefaults = [
    all,
    usd,
    cdf,
  ];

  static FinancialReportCurrencyOption? fromCode(String? code) {
    if (code == null || code.trim().isEmpty) return all;
    final normalized = code.trim().toUpperCase();
    for (final option in seededDefaults) {
      if (option.code == normalized) return option;
    }
    return null;
  }
}

/// Document PDF réellement reçu du backend (en mémoire).
@immutable
class FinancialReportDocument {
  const FinancialReportDocument({
    required this.bytes,
    required this.fileName,
    required this.contentType,
    required this.request,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
  final FinancialReportRequest request;

  int get sizeBytes => bytes.length;

  bool get isEmpty => bytes.isEmpty;

  /// Vérifie l'en-tête magique `%PDF-` indépendamment du Content-Type.
  bool get hasPdfSignature {
    const signature = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    if (bytes.length < signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }
}

/// Fichier PDF enregistré dans l'espace privé de l'application.
@immutable
class SavedFinancialReport {
  const SavedFinancialReport({
    required this.path,
    required this.fileName,
    required this.sizeBytes,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
}

/// Utilitaires de nommage et d'affichage du rapport.
abstract final class FinancialReportFileName {
  static String sanitize(
    String raw, {
    String fallback = 'rapport-financier.pdf',
  }) {
    var name = raw.trim();

    // Retire tout chemin fourni par un en-tête malveillant ou inattendu.
    name = name.split(RegExp(r'[\\/]')).last;
    name = name.replaceAll(RegExp(r'[\x00-\x1F<>:"|?*]'), '_');
    name = name.trim();

    if (name.isEmpty || name == '.pdf') {
      name = fallback;
    }

    if (!name.toLowerCase().endsWith('.pdf')) {
      name = '$name.pdf';
    }

    if (name.length > 120) {
      name = '${name.substring(0, 116)}.pdf';
    }

    return name;
  }
}

/// Formatage localisé sans dépendance supplémentaire.
abstract final class FinancialReportDateFormatter {
  static const List<String> _months = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  static String longDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  static String shortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes o';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1).replaceAll('.', ',')} Ko';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo';
  }
}

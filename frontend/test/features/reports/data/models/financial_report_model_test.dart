import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/reports/data/models/financial_report_model.dart';

void main() {
  group('FinancialReportRequest', () {
    test('envoie les dates, la devise normalisée et include_details', () {
      final request = FinancialReportRequest(
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 30),
        currencyCode: ' usd ',
        includeDetails: true,
      );

      expect(request.toQueryParameters(), {
        'start_date': '2026-11-01',
        'end_date': '2026-11-30',
        'currency_code': 'USD',
        'include_details': 'true',
      });
      expect(request.days, 30);
      expect(
        request.expectedFileName,
        'rapport-financier_2026-11-01_2026-11-30_USD.pdf',
      );
    });

    test('omet currency_code et envoie include_details=false par défaut', () {
      final request = FinancialReportRequest(
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 31),
      );

      expect(request.toQueryParameters(), {
        'start_date': '2026-01-01',
        'end_date': '2026-01-31',
        'include_details': 'false',
      });
      expect(
        request.expectedFileName,
        'rapport-financier_2026-01-01_2026-01-31.pdf',
      );
    });

    test('refuse une date de fin antérieure à la date de début', () {
      final request = FinancialReportRequest(
        startDate: DateTime(2026, 11, 30),
        endDate: DateTime(2026, 11, 1),
      );

      expect(request.isValid, isFalse);
      expect(
        request.validationMessage,
        'La date de fin doit être postérieure ou égale à la date de début.',
      );
    });

    test('accepte 366 jours et refuse au-delà', () {
      final exactly366 = FinancialReportRequest(
        startDate: DateTime(2024, 1, 1),
        endDate: DateTime(2024, 12, 31),
      );
      expect(exactly366.isValid, isTrue);
      expect(exactly366.days, 366);

      final tooLong = FinancialReportRequest(
        startDate: DateTime(2024, 1, 1),
        endDate: DateTime(2025, 1, 1),
      );
      expect(tooLong.isValid, isFalse);
      expect(
        tooLong.validationMessage,
        'La période du rapport ne peut pas dépasser 366 jours.',
      );
      expect(tooLong.days, 0);
    });

    test('les heures sont ignorées dans le calcul de la période', () {
      final request = FinancialReportRequest(
        startDate: DateTime(2026, 11, 1, 23, 59),
        endDate: DateTime(2026, 11, 2, 0, 1),
      );

      expect(request.days, 2);
      expect(request.toQueryParameters()['start_date'], '2026-11-01');
      expect(request.toQueryParameters()['end_date'], '2026-11-02');
    });
  });

  group('FinancialReportPeriodPreset', () {
    final now = DateTime(2026, 12, 2, 15, 30);

    test('calcule le mois courant', () {
      final range =
          FinancialReportPeriodPreset.currentMonth.range(now);
      expect(range.start, DateTime(2026, 12, 1));
      expect(range.end, DateTime(2026, 12, 31));
    });

    test('calcule le mois précédent', () {
      final range =
          FinancialReportPeriodPreset.previousMonth.range(now);
      expect(range.start, DateTime(2026, 11, 1));
      expect(range.end, DateTime(2026, 11, 30));
    });

    test('calcule l’année courante', () {
      final range =
          FinancialReportPeriodPreset.currentYear.range(now);
      expect(range.start, DateTime(2026, 1, 1));
      expect(range.end, DateTime(2026, 12, 31));
    });
  });

  group('FinancialReportCurrencyOption', () {
    test('mappe les codes connus et l’absence de filtre', () {
      expect(
        FinancialReportCurrencyOption.fromCode(null)?.isAll,
        isTrue,
      );
      expect(
        FinancialReportCurrencyOption.fromCode('usd')?.code,
        'USD',
      );
      expect(
        FinancialReportCurrencyOption.fromCode('CDF')?.code,
        'CDF',
      );
      expect(FinancialReportCurrencyOption.fromCode('EUR'), isNull);
    });
  });

  group('FinancialReportFileName', () {
    test('retire les chemins et force l’extension .pdf', () {
      expect(
        FinancialReportFileName.sanitize('../../evil'),
        'evil.pdf',
      );
      expect(
        FinancialReportFileName.sanitize('..\\..\\rapport'),
        'rapport.pdf',
      );
      expect(
        FinancialReportFileName.sanitize('rapport.PDF'),
        'rapport.PDF',
      );
    });

    test('remplace les caractères interdits et fournit un repli', () {
      expect(
        FinancialReportFileName.sanitize('rap:port*?.pdf'),
        'rap_port__.pdf',
      );
      expect(
        FinancialReportFileName.sanitize('   ', fallback: 'fallback.pdf'),
        'fallback.pdf',
      );
    });
  });

  group('FinancialReportDocument', () {
    test('détecte la signature PDF et calcule la taille', () {
      final request = FinancialReportRequest(
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 30),
      );
      final document = FinancialReportDocument(
        bytes: Uint8List.fromList(
          '%PDF-1.7\ncontenu'.codeUnits,
        ),
        fileName: 'rapport.pdf',
        contentType: 'application/pdf',
        request: request,
      );

      expect(document.hasPdfSignature, isTrue);
      expect(document.isEmpty, isFalse);
      expect(document.sizeBytes, document.bytes.length);

      final invalid = FinancialReportDocument(
        bytes: Uint8List.fromList('{"ok":true}'.codeUnits),
        fileName: 'rapport.pdf',
        contentType: 'application/pdf',
        request: request,
      );
      expect(invalid.hasPdfSignature, isFalse);
    });
  });

  group('FinancialReportDateFormatter', () {
    test('formate les dates et tailles de fichier', () {
      expect(
        FinancialReportDateFormatter.longDate(DateTime(2026, 12, 2)),
        '2 décembre 2026',
      );
      expect(
        FinancialReportDateFormatter.shortDate(DateTime(2026, 2, 9)),
        '09/02/2026',
      );
      expect(FinancialReportDateFormatter.fileSize(512), '512 o');
      expect(FinancialReportDateFormatter.fileSize(2048), '2,0 Ko');
    });
  });
}

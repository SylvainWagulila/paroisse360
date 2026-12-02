import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/features/reports/data/models/financial_report_model.dart';
import 'package:paroisse360/features/reports/data/services/device_report_file_service.dart';

void main() {
  late Directory baseDirectory;
  late DeviceReportFileService service;

  setUp(() async {
    baseDirectory = await Directory.systemTemp.createTemp('paroisse360_reports_');
    service = DeviceReportFileService(
      baseDirectoryProvider: () async => baseDirectory,
    );
  });

  tearDown(() async {
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  FinancialReportRequest request() => FinancialReportRequest(
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
  );

  FinancialReportDocument document({
    String? fileName,
    List<int>? bytes,
  }) {
    final requestValue = request();
    return FinancialReportDocument(
      bytes: Uint8List.fromList(
        bytes ?? '%PDF-1.7\ncontenu du rapport'.codeUnits,
      ),
      fileName: fileName ?? requestValue.expectedFileName,
      contentType: 'application/pdf',
      request: requestValue,
    );
  }

  Directory reportsDirectory() =>
      Directory('${baseDirectory.path}${Platform.pathSeparator}reports');

  test('écrit le PDF dans le dossier privé reports et conserve les octets',
      () async {
    final documentValue = document();

    final saved = await service.save(documentValue);

    expect(saved.fileName, documentValue.fileName);
    expect(saved.sizeBytes, documentValue.bytes.length);
    expect(
      saved.path,
      '${reportsDirectory().path}${Platform.pathSeparator}'
      '${documentValue.fileName}',
    );

    final file = File(saved.path);
    expect(await file.exists(), isTrue);
    expect(await file.readAsBytes(), documentValue.bytes);
  });

  test('crée le dossier reports s’il n’existe pas', () async {
    expect(await reportsDirectory().exists(), isFalse);

    final saved = await service.save(document());

    expect(await reportsDirectory().exists(), isTrue);
    expect(await File(saved.path).exists(), isTrue);
  });

  test('supprime les anciens PDF et laisse les autres fichiers intact', () async {
    final directory = reportsDirectory();
    await directory.create(recursive: true);

    final previousPdf = File(
      '${directory.path}${Platform.pathSeparator}ancien.pdf',
    );
    final unrelated = File(
      '${directory.path}${Platform.pathSeparator}notes.txt',
    );
    await previousPdf.writeAsBytes([1, 2, 3]);
    await unrelated.writeAsString('conserver');

    final saved = await service.save(document());

    expect(await previousPdf.exists(), isFalse);
    expect(await unrelated.exists(), isTrue);
    expect(await File(saved.path).exists(), isTrue);

    final pdfFiles = <String>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
        pdfFiles.add(entity.path);
      }
    }
    expect(pdfFiles, [saved.path]);
  });

  test('écrase un rapport du même nom sans créer de doublon', () async {
    final first = await service.save(
      document(bytes: '%PDF-1.7\npremière version'.codeUnits),
    );
    final second = await service.save(
      document(bytes: '%PDF-1.7\nseconde version'.codeUnits),
    );

    expect(second.path, first.path);
    expect(
      await File(second.path).readAsBytes(),
      '%PDF-1.7\nseconde version'.codeUnits,
    );

    final pdfFiles = <String>[];
    await for (final entity in reportsDirectory().list(followLinks: false)) {
      if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
        pdfFiles.add(entity.path);
      }
    }
    expect(pdfFiles, hasLength(1));
  });

  test('neutralise un nom de fichier contenant un chemin', () async {
    final saved = await service.save(
      document(fileName: '../../evil/rapport.pdf'),
    );

    expect(saved.fileName, 'rapport.pdf');
    expect(
      saved.path,
      endsWith('${Platform.pathSeparator}rapport.pdf'),
    );
    expect(
      saved.path,
      isNot(contains('${Platform.pathSeparator}..${Platform.pathSeparator}')),
    );
  });
}

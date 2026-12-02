import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/financial_report_model.dart';
import '../../domain/services/report_file_service.dart';

/// Fournit le répertoire de base du stockage privé (injectable en test).
typedef ReportBaseDirectoryProvider = Future<Directory> Function();

/// Implémentation Android/desktop du stockage et des actions natives.
///
/// Les PDF sont écrits dans `<documents privés de l'application>/reports/`.
/// Cet emplacement n'est pas publiquement accessible et ne nécessite aucune
/// permission de stockage Android. Un seul PDF est conservé : chaque nouvelle
/// génération remplace les précédents rapports de ce dossier.
class DeviceReportFileService implements ReportFileService {
  DeviceReportFileService({ReportBaseDirectoryProvider? baseDirectoryProvider})
    : _baseDirectoryProvider =
          baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  final ReportBaseDirectoryProvider _baseDirectoryProvider;

  static const String _folderName = 'reports';

  @override
  Future<SavedFinancialReport> save(FinancialReportDocument document) async {
    final baseDirectory = await _baseDirectoryProvider();
    final directory = Directory(
      '${baseDirectory.path}${Platform.pathSeparator}$_folderName',
    );
    await directory.create(recursive: true);

    await _removePreviousReports(directory);

    final fileName = FinancialReportFileName.sanitize(
      document.fileName,
      fallback: document.request.expectedFileName,
    );
    final file = File('${directory.path}${Platform.pathSeparator}$fileName');

    await file.writeAsBytes(document.bytes, flush: true);

    final written = await file.length();
    if (!await file.exists() || written != document.bytes.length) {
      throw const FileSystemException(
        'Le fichier PDF n\'a pas été écrit complètement.',
      );
    }

    return SavedFinancialReport(
      path: file.path,
      fileName: fileName,
      sizeBytes: written,
    );
  }

  @override
  Future<ReportFileActionResult> open(SavedFinancialReport file) async {
    final exists = await File(file.path).exists();
    if (!exists) {
      return const ReportFileActionResult.failure(
        'Le fichier PDF est introuvable. Générez à nouveau le rapport.',
      );
    }

    try {
      final result = await OpenFilex.open(file.path, type: 'application/pdf');
      return switch (result.type) {
        ResultType.done => const ReportFileActionResult.success(),
        ResultType.noAppToOpen => const ReportFileActionResult.unavailable(
          'Aucune application compatible n\'est installée pour ouvrir ce PDF.',
        ),
        ResultType.permissionDenied => const ReportFileActionResult.failure(
          'L\'application n\'a pas l\'autorisation d\'ouvrir ce fichier.',
        ),
        ResultType.fileNotFound => const ReportFileActionResult.failure(
          'Le fichier PDF est introuvable. Générez à nouveau le rapport.',
        ),
        ResultType.error => const ReportFileActionResult.failure(
          'Impossible d\'ouvrir le PDF sur cet appareil.',
        ),
      };
    } catch (_) {
      return const ReportFileActionResult.failure(
        'Impossible d\'ouvrir le PDF sur cet appareil.',
      );
    }
  }

  @override
  Future<ReportFileActionResult> share(SavedFinancialReport file) async {
    final exists = await File(file.path).exists();
    if (!exists) {
      return const ReportFileActionResult.failure(
        'Le fichier PDF est introuvable. Générez à nouveau le rapport.',
      );
    }

    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(file.path, mimeType: 'application/pdf', name: file.fileName),
          ],
          title: 'Rapport financier Paroisse360',
          subject: 'Rapport financier Paroisse360',
        ),
      );

      return switch (result.status) {
        ShareResultStatus.success => const ReportFileActionResult.success(),
        ShareResultStatus.dismissed => const ReportFileActionResult.dismissed(),
        ShareResultStatus.unavailable =>
          const ReportFileActionResult.unavailable(
            'Le partage n\'est pas disponible sur cet appareil.',
          ),
      };
    } catch (_) {
      return const ReportFileActionResult.failure(
        'Le partage du PDF a échoué. Réessayez.',
      );
    }
  }

  /// Supprime les rapports précédents pour ne pas accumuler de copies.
  Future<void> _removePreviousReports(Directory directory) async {
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File || !entity.path.toLowerCase().endsWith('.pdf')) {
        continue;
      }
      try {
        await entity.delete();
      } on FileSystemException {
        // Une suppression impossible ne doit pas empêcher l'écriture du
        // nouveau rapport ; l'écrasement éventuel reste géré par writeAsBytes.
      }
    }
  }
}

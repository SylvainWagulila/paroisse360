import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/member_card_model.dart';

/// Service de stockage local et d'actions natives pour les cartes PDF.
abstract interface class MemberCardFileService {
  Future<SavedMemberCard> save(
    MemberCardDocument document, {
    required String fallbackFileName,
  });

  Future<MemberCardFileActionResult> open(SavedMemberCard file);

  Future<MemberCardFileActionResult> share(
    SavedMemberCard file, {
    required String memberName,
  });
}

typedef MemberCardBaseDirectoryProvider = Future<Directory> Function();

/// Implémentation Android/desktop écrivant dans `<documents>/member_cards/`.
///
/// Un seul PDF de carte est conservé : chaque nouvelle génération supprime les
/// fichiers précédents de ce dossier pour éviter d'accumuler des copies.
class DeviceMemberCardFileService implements MemberCardFileService {
  DeviceMemberCardFileService({
    MemberCardBaseDirectoryProvider? baseDirectoryProvider,
  }) : _baseDirectoryProvider =
           baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  final MemberCardBaseDirectoryProvider _baseDirectoryProvider;

  static const String _folderName = 'member_cards';

  @override
  Future<SavedMemberCard> save(
    MemberCardDocument document, {
    required String fallbackFileName,
  }) async {
    final baseDirectory = await _baseDirectoryProvider();
    final directory = Directory(
      '${baseDirectory.path}${Platform.pathSeparator}$_folderName',
    );
    await directory.create(recursive: true);

    await _removePreviousCards(directory);

    final fileName = MemberCardFileName.sanitize(
      document.fileName,
      fallback: fallbackFileName,
    );
    final file = File('${directory.path}${Platform.pathSeparator}$fileName');

    await file.writeAsBytes(document.bytes, flush: true);

    final written = await file.length();
    if (!await file.exists() || written != document.bytes.length) {
      throw const FileSystemException(
        'La carte PDF n\'a pas été écrite complètement.',
      );
    }

    return SavedMemberCard(
      path: file.path,
      fileName: fileName,
      sizeBytes: written,
    );
  }

  @override
  Future<MemberCardFileActionResult> open(SavedMemberCard file) async {
    final exists = await File(file.path).exists();
    if (!exists) {
      return const MemberCardFileActionResult.failure(
        'Le fichier PDF est introuvable. Générez à nouveau la carte.',
      );
    }

    try {
      final result = await OpenFilex.open(file.path, type: 'application/pdf');
      return switch (result.type) {
        ResultType.done => const MemberCardFileActionResult.success(),
        ResultType.noAppToOpen => const MemberCardFileActionResult.unavailable(
          'Aucune application compatible n\'est installée pour ouvrir ce PDF.',
        ),
        ResultType.permissionDenied => const MemberCardFileActionResult.failure(
          'L\'application n\'a pas l\'autorisation d\'ouvrir ce fichier.',
        ),
        ResultType.fileNotFound => const MemberCardFileActionResult.failure(
          'Le fichier PDF est introuvable. Générez à nouveau la carte.',
        ),
        ResultType.error => const MemberCardFileActionResult.failure(
          'Impossible d\'ouvrir le PDF sur cet appareil.',
        ),
      };
    } catch (_) {
      return const MemberCardFileActionResult.failure(
        'Impossible d\'ouvrir le PDF sur cet appareil.',
      );
    }
  }

  @override
  Future<MemberCardFileActionResult> share(
    SavedMemberCard file, {
    required String memberName,
  }) async {
    final exists = await File(file.path).exists();
    if (!exists) {
      return const MemberCardFileActionResult.failure(
        'Le fichier PDF est introuvable. Générez à nouveau la carte.',
      );
    }

    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(file.path, mimeType: 'application/pdf', name: file.fileName),
          ],
          title: 'Carte de membre — $memberName',
          subject: 'Carte de membre Paroisse360 — $memberName',
        ),
      );

      return switch (result.status) {
        ShareResultStatus.success => const MemberCardFileActionResult.success(),
        ShareResultStatus.dismissed =>
          const MemberCardFileActionResult.dismissed(),
        ShareResultStatus.unavailable =>
          const MemberCardFileActionResult.unavailable(
            'Le partage n\'est pas disponible sur cet appareil.',
          ),
      };
    } catch (_) {
      return const MemberCardFileActionResult.failure(
        'Le partage de la carte PDF a échoué. Réessayez.',
      );
    }
  }

  Future<void> _removePreviousCards(Directory directory) async {
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
        try {
          await entity.delete();
        } catch (_) {
          // Meilleur effort pour éviter l'accumulation de copies.
        }
      }
    }
  }
}


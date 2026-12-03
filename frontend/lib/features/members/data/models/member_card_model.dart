import 'package:flutter/foundation.dart';

/// Document PDF binaire de carte de membre retourné par le backend.
@immutable
class MemberCardDocument {
  const MemberCardDocument({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
}

/// Carte de membre PDF enregistrée dans le stockage privé de l'application.
@immutable
class SavedMemberCard {
  const SavedMemberCard({
    required this.path,
    required this.fileName,
    required this.sizeBytes,
  });

  final String path;
  final String fileName;
  final int sizeBytes;
}

enum MemberCardFileActionStatus {
  success,
  dismissed,
  unavailable,
  failure,
}

/// Résultat d'une action native sur la carte PDF (ouverture ou partage).
@immutable
class MemberCardFileActionResult {
  const MemberCardFileActionResult._({
    required this.status,
    this.message,
  });

  const MemberCardFileActionResult.success()
      : this._(status: MemberCardFileActionStatus.success);

  const MemberCardFileActionResult.dismissed()
      : this._(status: MemberCardFileActionStatus.dismissed);

  const MemberCardFileActionResult.unavailable(String message)
      : this._(
          status: MemberCardFileActionStatus.unavailable,
          message: message,
        );

  const MemberCardFileActionResult.failure(String message)
      : this._(
          status: MemberCardFileActionStatus.failure,
          message: message,
        );

  final MemberCardFileActionStatus status;
  final String? message;

  bool get isSuccess => status == MemberCardFileActionStatus.success;
}

/// Nettoie et normalise les noms de fichiers PDF de carte de membre.
abstract final class MemberCardFileName {
  static String expectedFor({
    required int memberId,
    required String memberNumber,
  }) {
    final sanitizedNumber = memberNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    final suffix = sanitizedNumber.isNotEmpty ? sanitizedNumber : 'membre-$memberId';
    return 'carte-membre_$suffix.pdf';
  }

  static String sanitize(String? raw, {required String fallback}) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final cleaned = raw
        .trim()
        .split(RegExp(r'[/\\]'))
        .last
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
      return fallback;
    }
    return cleaned.toLowerCase().endsWith('.pdf') ? cleaned : '$cleaned.pdf';
  }
}


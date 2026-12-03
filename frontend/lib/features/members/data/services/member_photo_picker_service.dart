import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Photo sélectionnée localement avant confirmation d'envoi.
@immutable
class PickedMemberPhoto {
  const PickedMemberPhoto({
    required this.filePath,
    required this.fileName,
    required this.bytes,
    required this.sizeBytes,
  });

  final String filePath;
  final String fileName;
  final Uint8List bytes;
  final int sizeBytes;
}

/// Exception métier lors de la sélection ou validation locale d'une photo.
class MemberPhotoPickException implements Exception {
  const MemberPhotoPickException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstraction de sélection de photo (injectable en test).
abstract interface class MemberPhotoPickerService {
  Future<PickedMemberPhoto?> pickFromGallery();
}

/// Implémentation utilisant `image_picker` (Android Photo Picker / galerie).
class DeviceMemberPhotoPickerService implements MemberPhotoPickerService {
  DeviceMemberPhotoPickerService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Limite backend : `max:5120` Ko (5 Mo).
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  static const Set<String> allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  @override
  Future<PickedMemberPhoto?> pickFromGallery() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return null;

      final fileName = picked.name.isNotEmpty
          ? picked.name
          : picked.path.split(RegExp(r'[/\\]')).last;
      final extension = _extensionOf(fileName);

      if (extension == null || !allowedExtensions.contains(extension)) {
        throw const MemberPhotoPickException(
          'Format non supporté. Choisissez une image JPEG, PNG ou WebP.',
        );
      }

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        throw const MemberPhotoPickException(
          'Le fichier image sélectionné est vide.',
        );
      }

      if (bytes.length > maxPhotoBytes) {
        throw const MemberPhotoPickException(
          'La photo dépasse la limite autorisée de 5 Mo.',
        );
      }

      return PickedMemberPhoto(
        filePath: picked.path,
        fileName: fileName,
        bytes: bytes,
        sizeBytes: bytes.length,
      );
    } on MemberPhotoPickException {
      rethrow;
    } on PlatformException catch (e) {
      if (e.code == 'photo_access_denied' ||
          e.code == 'camera_access_denied' ||
          e.code == 'permission_denied') {
        throw const MemberPhotoPickException(
          'L\'accès à la galerie a été refusé. Autorisez l\'accès dans les paramètres Android.',
        );
      }
      throw const MemberPhotoPickException(
        'Impossible d\'accéder à la galerie sur cet appareil.',
      );
    } catch (_) {
      throw const MemberPhotoPickException(
        'Impossible de lire la photo sélectionnée.',
      );
    }
  }

  static String? _extensionOf(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return null;
    return fileName.substring(dot + 1).toLowerCase();
  }
}


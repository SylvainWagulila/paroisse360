import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/member_card_model.dart';
import '../models/member_model.dart';

/// Source de données HTTP du module Membres.
///
/// Appelle uniquement les endpoints `/members` définis en Phase 5A.
/// Le token Bearer est injecté par [AuthInterceptor] déjà configuré sur Dio.
class MemberRemoteDataSource {
  MemberRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _basePath = '/members';

  /// Liste paginée avec recherche et filtres.
  Future<MemberPage> list(MemberListParams params) async {
    try {
      final response = await _dio.get<dynamic>(
        _basePath,
        queryParameters: params.toQueryParameters(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Réponse de liste invalide.');
      }
      return MemberPage.fromJson(body);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Fiche détaillée d'un fidèle.
  Future<MemberModel> show(int id) async {
    try {
      final response = await _dio.get<dynamic>('$_basePath/$id');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de détail invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Crée un nouveau fidèle.
  Future<MemberModel> create(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post<dynamic>(_basePath, data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de création invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Met à jour un fidèle existant.
  Future<MemberModel> update(int id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put<dynamic>('$_basePath/$id', data: data);
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de mise à jour invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Archive un fidèle (sans suppression physique).
  Future<MemberModel> archive(int id, {String? reason}) async {
    try {
      final response = await _dio.post<dynamic>(
        '$_basePath/$id/archive',
        data: reason != null ? {'reason': reason} : {},
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse d\'archivage invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Restaure un fidèle archivé.
  Future<MemberModel> restore(int id) async {
    try {
      final response = await _dio.post<dynamic>('$_basePath/$id/restore');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de restauration invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Télécharge la photo privée d'un fidèle (`GET /members/{id}/photo`).
  Future<Uint8List> fetchPhotoBytes(int id) async {
    try {
      final response = await _dio.get<dynamic>(
        '$_basePath/$id/photo',
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': 'image/jpeg,image/png,image/webp'},
        ),
      );
      if (response.statusCode != 200) {
        throw ApiException.fromResponsePayload(
          statusCode: response.statusCode,
          data: _jsonPayload(response.data) ?? response.data,
        );
      }

      final bytes = _asBytes(response.data);
      if (bytes == null || bytes.isEmpty) {
        throw const ApiException(
          message: 'La photo renvoyée par le serveur est vide.',
          code: 'INVALID_IMAGE',
        );
      }

      final contentType =
          response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ?? '';
      if (contentType.isNotEmpty &&
          !contentType.startsWith('image/jpeg') &&
          !contentType.startsWith('image/png') &&
          !contentType.startsWith('image/webp')) {
        throw const ApiException(
          message: 'Le format de photo renvoyé par le serveur est invalide.',
          code: 'INVALID_IMAGE',
        );
      }

      return bytes;
    } on DioException catch (e) {
      throw _mapBytesDioException(e);
    } on ApiException {
      rethrow;
    }
  }

  /// Envoie ou remplace la photo d'un fidèle (`POST /members/{id}/photo`).
  Future<MemberModel> uploadPhoto(
    int id, {
    required String filePath,
    required String fileName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(filePath, filename: fileName),
      });
      final response = await _dio.post<dynamic>(
        '$_basePath/$id/photo',
        data: formData,
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de mise à jour photo invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Supprime la photo d'un fidèle (`DELETE /members/{id}/photo`).
  Future<MemberModel> deletePhoto(int id) async {
    try {
      final response = await _dio.delete<dynamic>('$_basePath/$id/photo');
      final body = response.data;
      if (body is! Map<String, dynamic> || body['data'] is! Map) {
        throw const FormatException('Réponse de suppression photo invalide.');
      }
      return MemberModel.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  /// Télécharge la carte de membre PDF (`GET /members/{id}/card/pdf`).
  Future<MemberCardDocument> downloadCardPdf(
    int id, {
    required String fallbackFileName,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '$_basePath/$id/card/pdf',
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': 'application/pdf'},
        ),
      );

      if (response.statusCode != 200) {
        throw ApiException.fromResponsePayload(
          statusCode: response.statusCode,
          data: _jsonPayload(response.data) ?? response.data,
        );
      }

      final bytes = _asBytes(response.data);
      if (bytes == null || bytes.isEmpty) {
        throw const ApiException(
          message: 'Le serveur a renvoyé un document vide. Réessayez.',
          code: 'INVALID_DOCUMENT',
        );
      }

      final contentType =
          response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ?? '';
      if (contentType.isNotEmpty && !contentType.startsWith('application/pdf')) {
        throw const ApiException(
          message: 'La réponse du serveur n\'est pas un PDF valide.',
          code: 'INVALID_DOCUMENT',
        );
      }

      if (!_hasPdfSignature(bytes)) {
        throw const ApiException(
          message: 'Le fichier reçu n\'est pas un PDF valide.',
          code: 'INVALID_DOCUMENT',
        );
      }

      final headerFileName = _filenameFromContentDisposition(
        response.headers.value('content-disposition'),
      );
      final fileName = MemberCardFileName.sanitize(
        headerFileName ?? fallbackFileName,
        fallback: fallbackFileName,
      );

      return MemberCardDocument(
        bytes: bytes,
        fileName: fileName,
        contentType: 'application/pdf',
      );
    } on DioException catch (e) {
      throw _mapBytesDioException(e);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  ApiException _mapBytesDioException(DioException error) {
    if (error.type != DioExceptionType.badResponse) {
      return ApiException.fromDioException(error);
    }

    final response = error.response;
    final payload = _jsonPayload(response?.data);
    if (payload != null) {
      return ApiException.fromResponsePayload(
        statusCode: response?.statusCode,
        data: payload,
      );
    }

    return ApiException.fromDioException(error);
  }

  Map<String, dynamic>? _jsonPayload(dynamic data) {
    final bytes = _asBytes(data);
    if (bytes == null || bytes.isEmpty) return null;

    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  Uint8List? _asBytes(dynamic data) {
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    return null;
  }

  bool _hasPdfSignature(Uint8List bytes) {
    return bytes.length >= 5 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46 &&
        bytes[4] == 0x2D;
  }

  static final RegExp _utf8Filename = RegExp(
    r"filename\*\s*=\s*UTF-8''([^;]+)",
    caseSensitive: false,
  );
  static final RegExp _quotedFilename = RegExp(
    r'filename\s*=\s*"([^"]*)"',
    caseSensitive: false,
  );
  static final RegExp _plainFilename = RegExp(
    r'filename\s*=\s*([^;]+)',
    caseSensitive: false,
  );

  String? _filenameFromContentDisposition(String? header) {
    if (header == null || header.trim().isEmpty) return null;
    final utf8Match = _utf8Filename.firstMatch(header);
    if (utf8Match != null) {
      return Uri.decodeComponent(utf8Match.group(1)!.trim());
    }
    final quotedMatch = _quotedFilename.firstMatch(header);
    if (quotedMatch != null) {
      return quotedMatch.group(1)!.trim();
    }
    final plainMatch = _plainFilename.firstMatch(header);
    if (plainMatch != null) {
      return plainMatch.group(1)!.trim();
    }
    return null;
  }
}


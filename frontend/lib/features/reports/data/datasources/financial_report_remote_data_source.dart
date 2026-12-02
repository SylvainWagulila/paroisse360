import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../models/financial_report_model.dart';

/// Source de données HTTP du rapport financier PDF.
///
/// Consomme l'unique endpoint Phase 10A :
/// `GET /api/v1/reports/financial/pdf`.
/// Le token Bearer est injecté par [AuthInterceptor] déjà configuré sur Dio.
class FinancialReportRemoteDataSource {
  FinancialReportRemoteDataSource(this._dio);

  final Dio _dio;

  static const String _path = '/reports/financial/pdf';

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

  /// Télécharge le PDF binaire correspondant à [request].
  Future<FinancialReportDocument> generate(
    FinancialReportRequest request,
  ) async {
    try {
      final response = await _dio.get<dynamic>(
        _path,
        queryParameters: request.toQueryParameters(),
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': 'application/pdf'},
        ),
      );

      return _parseResponse(response, request);
    } on DioException catch (error) {
      throw _mapDioException(error);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException(
        message: 'La réponse du serveur est invalide. Réessayez.',
        code: 'MALFORMED_RESPONSE',
      );
    }
  }

  FinancialReportDocument _parseResponse(
    Response<dynamic> response,
    FinancialReportRequest request,
  ) {
    if (response.statusCode != 200) {
      throw ApiException.fromResponsePayload(
        statusCode: response.statusCode,
        data: response.data,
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
    final fileName = FinancialReportFileName.sanitize(
      headerFileName ?? request.expectedFileName,
      fallback: request.expectedFileName,
    );

    return FinancialReportDocument(
      bytes: bytes,
      fileName: fileName,
      contentType: 'application/pdf',
      request: request,
    );
  }

  ApiException _mapDioException(DioException error) {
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

  /// Les erreurs PDF arrivent en `ResponseType.bytes` : on décode le JSON
  /// renvoyé par le backend pour conserver son message et ses erreurs 422.
  Map<String, dynamic>? _jsonPayload(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }

    String? text;
    if (data is String) {
      text = data;
    } else {
      final bytes = _asBytes(data);
      if (bytes != null) {
        text = utf8.decode(bytes, allowMalformed: true);
      }
    }

    if (text == null || text.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(text);
      return decoded is Map<String, dynamic> ? decoded : null;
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
    const signature = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    if (bytes.length < signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }
    return true;
  }

  String? _filenameFromContentDisposition(String? header) {
    if (header == null || header.trim().isEmpty) return null;

    final utf8Match = _utf8Filename.firstMatch(header);
    if (utf8Match != null) {
      try {
        final decoded = Uri.decodeComponent(utf8Match.group(1)!.trim());
        if (decoded.isNotEmpty) return decoded;
      } on ArgumentError {
        // En-tête malformé : on tente les variantes suivantes.
      }
    }

    final quoted = _quotedFilename.firstMatch(header)?.group(1)?.trim();
    if (quoted != null && quoted.isNotEmpty) return quoted;

    final plain = _plainFilename.firstMatch(header)?.group(1)?.trim();
    if (plain != null && plain.isNotEmpty) {
      return plain.replaceAll('"', '').trim();
    }

    return null;
  }
}

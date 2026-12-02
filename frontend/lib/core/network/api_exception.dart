import 'package:dio/dio.dart';

/// Erreur réseau/API normalisée pour toute l'application.
///
/// Les widgets n'utilisent jamais les exceptions Dio directement : elles
/// reçoivent un message compréhensible et, pour les erreurs 422, les erreurs
/// de validation par champ.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.code,
    this.statusCode,
    this.validationErrors,
  });

  final String message;
  final String? code;
  final int? statusCode;
  final Map<String, List<String>>? validationErrors;

  bool get isUnauthorized => statusCode == 401;

  bool get isForbidden => statusCode == 403;

  bool get isNotFound => statusCode == 404;

  bool get isValidationError => statusCode == 422;

  bool get isRateLimited => statusCode == 429;

  bool get isServerError => statusCode != null && statusCode! >= 500;

  bool get isNetworkError =>
      code == 'NETWORK_ERROR' ||
      code == 'TIMEOUT' ||
      code == 'BAD_CERTIFICATE' ||
      code == 'REQUEST_CANCELLED';

  bool get isInvalidCredentials =>
      statusCode == 401 && code == 'INVALID_CREDENTIALS';

  bool get isAccountInactive => statusCode == 403 && code == 'ACCOUNT_INACTIVE';

  factory ApiException.fromDioException(DioException exception) {
    switch (exception.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message: 'Le serveur met trop de temps à répondre. Réessayez.',
          code: 'TIMEOUT',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message:
              'Impossible de joindre le serveur. Vérifiez votre connexion.',
          code: 'NETWORK_ERROR',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'La connexion sécurisée au serveur a échoué.',
          code: 'BAD_CERTIFICATE',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'La requête a été annulée.',
          code: 'REQUEST_CANCELLED',
        );
      case DioExceptionType.badResponse:
        return _fromResponse(exception.response);
      case DioExceptionType.unknown:
        return const ApiException(
          message: 'Une erreur inattendue est survenue. Réessayez.',
          code: 'UNKNOWN_ERROR',
        );
    }
  }

  static ApiException _fromResponse(Response<dynamic>? response) {
    return ApiException.fromResponsePayload(
      statusCode: response?.statusCode,
      data: response?.data,
    );
  }

  /// Construit une [ApiException] depuis le corps JSON d'une réponse HTTP.
  ///
  /// Utile pour les endpoints binaires (PDF) dont les erreurs sont renvoyées en
  /// JSON alors que la requête utilise `ResponseType.bytes`.
  factory ApiException.fromResponsePayload({
    required int? statusCode,
    dynamic data,
  }) {
    final body = data is Map<String, dynamic> ? data : null;

    final message = body?['message'];
    final code = body?['code'];

    return ApiException(
      message: message is String && message.isNotEmpty
          ? message
          : _defaultMessage(statusCode),
      code: code is String ? code : null,
      statusCode: statusCode,
      validationErrors: _parseValidationErrors(body?['errors']),
    );
  }

  static Map<String, List<String>>? _parseValidationErrors(dynamic errors) {
    if (errors is! Map) {
      return null;
    }

    final parsed = <String, List<String>>{};

    errors.forEach((key, value) {
      if (key is! String) {
        return;
      }

      if (value is List) {
        parsed[key] = value.map((item) => item.toString()).toList();
      } else if (value != null) {
        parsed[key] = [value.toString()];
      }
    });

    return parsed.isEmpty ? null : parsed;
  }

  static String _defaultMessage(int? statusCode) {
    return switch (statusCode) {
      401 => 'Votre session a expiré. Veuillez vous reconnecter.',
      403 => "Vous n'êtes pas autorisé à effectuer cette action.",
      404 => 'La ressource demandée est introuvable.',
      422 => 'Les données fournies sont invalides.',
      429 => 'Trop de requêtes. Veuillez patienter avant de réessayer.',
      final status? when status >= 500 =>
        'Le serveur rencontre un problème. Réessayez plus tard.',
      _ => 'Une erreur est survenue lors de la communication avec le serveur.',
    };
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

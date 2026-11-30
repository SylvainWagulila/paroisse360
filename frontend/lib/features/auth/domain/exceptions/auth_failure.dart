import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';

/// Nature d'une erreur d'authentification, exploitable par l'interface.
enum AuthFailureType {
  invalidCredentials,
  accountInactive,
  validation,
  rateLimited,
  unauthorized,
  forbidden,
  network,
  server,
  malformedResponse,
  storage,
  unknown,
}

/// Erreur d'authentification normalisée.
///
/// Les widgets n'utilisent jamais `DioException` ou `ApiException`
/// directement : ils reçoivent un message compréhensible et les éventuelles
/// erreurs de validation par champ.
@immutable
class AuthFailure implements Exception {
  const AuthFailure({
    required this.type,
    required this.message,
    this.statusCode,
    this.code,
    this.fieldErrors = const {},
  });

  final AuthFailureType type;
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, List<String>> fieldErrors;

  bool get isSessionInvalid =>
      type == AuthFailureType.unauthorized ||
      type == AuthFailureType.accountInactive;

  bool get isNetwork => type == AuthFailureType.network;

  bool get hasFieldErrors => fieldErrors.isNotEmpty;

  String? firstFieldError(String field) {
    final errors = fieldErrors[field];
    return errors == null || errors.isEmpty ? null : errors.first;
  }

  factory AuthFailure.fromApiException(ApiException exception) {
    final type = switch (exception) {
      ApiException(isInvalidCredentials: true) =>
        AuthFailureType.invalidCredentials,
      ApiException(isAccountInactive: true) => AuthFailureType.accountInactive,
      ApiException(isValidationError: true) => AuthFailureType.validation,
      ApiException(isRateLimited: true) => AuthFailureType.rateLimited,
      ApiException(isUnauthorized: true) => AuthFailureType.unauthorized,
      ApiException(isForbidden: true) => AuthFailureType.forbidden,
      ApiException(isNetworkError: true) => AuthFailureType.network,
      ApiException(isServerError: true) => AuthFailureType.server,
      _ => AuthFailureType.unknown,
    };

    return AuthFailure(
      type: type,
      message: _messageFor(type, exception),
      statusCode: exception.statusCode,
      code: exception.code,
      fieldErrors: exception.validationErrors ?? const {},
    );
  }

  static AuthFailure malformedResponse() => const AuthFailure(
    type: AuthFailureType.malformedResponse,
    message:
        'La réponse du serveur est inattendue. Contactez l’administrateur.',
  );

  static AuthFailure storage() => const AuthFailure(
    type: AuthFailureType.storage,
    message:
        'Impossible d’enregistrer la session sur cet appareil. Réessayez.',
  );

  static AuthFailure unknown() => const AuthFailure(
    type: AuthFailureType.unknown,
    message: 'Une erreur inattendue est survenue. Réessayez.',
  );

  static String _messageFor(
    AuthFailureType type,
    ApiException exception,
  ) {
    return switch (type) {
      AuthFailureType.invalidCredentials =>
        'Email ou mot de passe incorrect.',
      AuthFailureType.accountInactive =>
        'Ce compte est désactivé. Contactez un administrateur.',
      AuthFailureType.validation =>
        'Vérifiez les informations saisies.',
      AuthFailureType.rateLimited =>
        'Trop de tentatives de connexion. Patientez une minute avant de réessayer.',
      AuthFailureType.unauthorized =>
        'Votre session a expiré. Veuillez vous reconnecter.',
      AuthFailureType.forbidden =>
        'Vous n’êtes pas autorisé à accéder à cette ressource.',
      AuthFailureType.network =>
        'Impossible de joindre le serveur. Vérifiez que le backend est démarré et que votre connexion fonctionne.',
      AuthFailureType.server =>
        'Le serveur rencontre un problème. Réessayez plus tard.',
      AuthFailureType.malformedResponse ||
      AuthFailureType.storage ||
      AuthFailureType.unknown => exception.message,
    };
  }

  @override
  String toString() => 'AuthFailure($type, $statusCode, $code): $message';
}

import 'package:flutter/foundation.dart';

import 'auth_user.dart';

/// Résultat d'une connexion réussie : token Bearer + utilisateur.
@immutable
class AuthSession {
  const AuthSession({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  final String token;
  final String tokenType;
  final AuthUser user;

  /// Parse le corps complet de `POST /api/v1/auth/login`.
  factory AuthSession.fromApiResponse(dynamic body) {
    final data = _extractData(body);
    final token = data['token'];
    final tokenType = data['token_type'];
    final user = data['user'];

    if (token is! String || token.isEmpty || user is! Map) {
      throw const FormatException('Réponse de connexion invalide.');
    }

    return AuthSession(
      token: token,
      tokenType: tokenType is String && tokenType.isNotEmpty
          ? tokenType
          : 'Bearer',
      user: AuthUser.fromJson(Map<String, dynamic>.from(user)),
    );
  }

  static Map<String, dynamic> _extractData(dynamic body) {
    if (body is! Map) {
      throw const FormatException('Réponse API invalide.');
    }

    final data = body['data'];
    if (data is! Map) {
      throw const FormatException('Champ data absent de la réponse API.');
    }

    return Map<String, dynamic>.from(data);
  }

  @override
  String toString() => 'AuthSession(tokenType: $tokenType, user: $user)';
}

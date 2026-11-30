import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/session_expiry_notifier.dart';
import '../../core/storage/token_storage.dart';

/// Stockage sécurisé du token, partagé par l'intercepteur et le module auth.
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});

/// Signal global d'expiration de session (401 sur requête authentifiée).
final sessionExpiryProvider = Provider<SessionExpiryNotifier>((ref) {
  final notifier = SessionExpiryNotifier();
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Client HTTP unique de l'application.
final dioProvider = Provider<Dio>((ref) {
  return DioClient.create(
    tokenStorage: ref.watch(tokenStorageProvider),
    onUnauthorized: ref.watch(sessionExpiryProvider).notifyUnauthorized,
  );
});

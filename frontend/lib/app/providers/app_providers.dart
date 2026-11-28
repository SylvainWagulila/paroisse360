import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/storage/token_storage.dart';

/// Stockage sécurisé du token, partagé par l'intercepteur et le futur module auth.
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});

/// Client HTTP unique de l'application.
final dioProvider = Provider<Dio>((ref) {
  return DioClient.create(tokenStorage: ref.watch(tokenStorageProvider));
});

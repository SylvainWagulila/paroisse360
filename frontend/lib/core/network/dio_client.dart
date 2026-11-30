import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/safe_log_interceptor.dart';
import 'interceptors/unauthorized_interceptor.dart';

/// Fabrique le client HTTP unique de l'application.
abstract final class DioClient {
  static Dio create({
    required TokenStorage tokenStorage,
    void Function()? onUnauthorized,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        responseType: ResponseType.json,
      ),
    );

    dio.interceptors.add(AuthInterceptor(tokenStorage));

    if (onUnauthorized != null) {
      dio.interceptors.add(
        UnauthorizedInterceptor(onUnauthorized: onUnauthorized),
      );
    }

    if (kDebugMode) {
      dio.interceptors.add(SafeLogInterceptor());
    }

    return dio;
  }
}

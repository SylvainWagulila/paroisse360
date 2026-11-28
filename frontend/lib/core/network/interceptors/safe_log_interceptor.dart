import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Journalisation réseau minimale et sûre.
///
/// Ne journalise jamais les headers (Authorization), les corps de requête ou
/// de réponse, ni les paramètres susceptibles de contenir des données
/// personnelles.
class SafeLogInterceptor extends Interceptor {
  final Map<RequestOptions, DateTime> _startedAt = {};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _startedAt[options] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(
      response.requestOptions,
      statusCode: response.statusCode,
      suffix: 'OK',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(
      err.requestOptions,
      statusCode: err.response?.statusCode,
      suffix: 'ERREUR',
    );
    handler.next(err);
  }

  void _log(
    RequestOptions options, {
    required int? statusCode,
    required String suffix,
  }) {
    if (!kDebugMode) {
      return;
    }

    final startedAt = _startedAt.remove(options);
    final duration = startedAt == null
        ? ''
        : ' (${DateTime.now().difference(startedAt).inMilliseconds} ms)';

    debugPrint(
      '[API] ${options.method} ${options.uri.path} '
      '-> ${statusCode ?? 'réseau'} $suffix$duration',
    );
  }
}

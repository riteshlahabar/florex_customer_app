import 'dart:async';

import 'package:dio/dio.dart';

import '../../storage/session_store.dart';
import '../session_expiry.dart';
import '../token_refresher.dart';

/// On a 401 for an authenticated call: refresh the token once and replay the
/// request. Concurrent 401s share one refresh (single-flight). A failed
/// refresh clears the session and signals expiry; it never loops.
class RefreshInterceptor extends Interceptor {
  RefreshInterceptor({required this._dio, required this._refresher, required this._sessions, required this._expiry});

  static const _retriedKey = 'florex.retried';

  final Dio _dio;
  final TokenRefresher _refresher;
  final SessionStore _sessions;
  final SessionExpirySignal _expiry;
  Future<bool>? _inFlight;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final eligible = err.response?.statusCode == 401 &&
        options.headers.containsKey('Authorization') &&
        options.extra[_retriedKey] != true &&
        !options.path.startsWith('/auth/');

    if (!eligible) return handler.next(err);

    final refreshed = await _refreshOnce();
    if (!refreshed) {
      await _sessions.clear();
      _expiry.notify();
      return handler.next(err);
    }

    try {
      options.extra[_retriedKey] = true;
      options.headers.remove('Authorization'); // AuthInterceptor adds the new one.
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<bool> _refreshOnce() {
    final running = _inFlight;
    if (running != null) return running;
    final future = _refresher.refresh().whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }
}

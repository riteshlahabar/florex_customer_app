import 'dart:async';

import 'package:dio/dio.dart';

import '../../storage/session_store.dart';
import '../session_expiry.dart';
import '../token_refresher.dart';

/// On a 401 for an authenticated call: refresh the token once and replay the
/// request. Concurrent 401s share one refresh (single-flight). A failed
/// refresh, or a 401 on the replayed call, clears the session and signals
/// expiry; it never loops.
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
    final isAuthed401 = err.response?.statusCode == 401 &&
        options.headers.containsKey('Authorization') &&
        !options.path.startsWith('/auth/');
    if (!isAuthed401) return handler.next(err);

    // Already refreshed and replayed, and the new token was refused too: the
    // session is dead. Clear it and sign out rather than keep a token the
    // server rejects.
    if (options.extra[_retriedKey] == true) {
      await _expire();
      return handler.next(err);
    }

    final refreshed = await _refreshOnce();
    if (!refreshed) {
      await _expire();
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

  Future<void> _expire() async {
    await _sessions.clear();
    _expiry.notify();
  }

  Future<bool> _refreshOnce() {
    final running = _inFlight;
    if (running != null) return running;
    final future = _refresher.refresh().whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }
}

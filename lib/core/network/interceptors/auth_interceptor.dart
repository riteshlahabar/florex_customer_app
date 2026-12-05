import 'package:dio/dio.dart';

import '../../storage/session_store.dart';

/// Attaches `Authorization: Bearer <token>` when a session exists.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._sessions);

  final SessionStore _sessions;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final session = await _sessions.read();
    if (session != null) options.headers['Authorization'] = 'Bearer ${session.token}';
    handler.next(options);
  }
}

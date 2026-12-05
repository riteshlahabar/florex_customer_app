import 'package:dio/dio.dart';

import '../storage/session_store.dart';

/// Rotates the Sanctum token. One implementation calls `POST /auth/refresh`;
/// tests substitute a fake.
abstract interface class TokenRefresher {
  /// Returns true when a new token was stored.
  Future<bool> refresh();
}

/// Calls `/auth/refresh` on a bare Dio (no refresh interceptor), so a failed
/// refresh can never trigger another refresh.
class ApiTokenRefresher implements TokenRefresher {
  ApiTokenRefresher({required Dio bareDio, required this._sessions}) : _dio = bareDio;

  final Dio _dio;
  final SessionStore _sessions;

  @override
  Future<bool> refresh() async {
    final current = await _sessions.read();
    if (current == null) return false;
    try {
      final response = await _dio.post<Object?>(
        '/auth/refresh',
        options: Options(headers: {'Authorization': 'Bearer ${current.token}', 'Accept': 'application/json'}),
      );
      final body = response.data;
      final data = body is Map<String, dynamic> ? body['data'] : null;
      if (data is! Map<String, dynamic> || data['token'] is! String) return false;
      final expiry = data['expires_at_iso'];
      await _sessions.save(StoredSession(
        token: data['token'] as String,
        expiresAt: expiry is String ? DateTime.tryParse(expiry) : null,
      ));
      return true;
    } on DioException {
      return false;
    }
  }
}

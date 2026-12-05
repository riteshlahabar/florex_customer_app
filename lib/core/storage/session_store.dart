import 'package:flutter/foundation.dart';

import 'secure_store.dart';

/// The Sanctum token and when it expires.
@immutable
class StoredSession {
  const StoredSession({required this.token, this.expiresAt});

  final String token;
  final DateTime? expiresAt;

  bool expiresWithin(Duration window, DateTime now) =>
      expiresAt != null && expiresAt!.isBefore(now.add(window));
}

/// Reads and writes the session token. Interface so the HTTP layer and the
/// auth repository depend on the abstraction, not on secure storage.
abstract interface class SessionStore {
  Future<StoredSession?> read();
  Future<void> save(StoredSession session);
  Future<void> clear();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore(this._store);

  static const _tokenKey = 'florex.session.token';
  static const _expiryKey = 'florex.session.expires_at';

  final SecureStore _store;

  @override
  Future<StoredSession?> read() async {
    final token = await _store.read(_tokenKey);
    if (token == null || token.isEmpty) return null;
    final expiry = await _store.read(_expiryKey);
    return StoredSession(token: token, expiresAt: expiry == null ? null : DateTime.tryParse(expiry));
  }

  @override
  Future<void> save(StoredSession session) async {
    await _store.write(_tokenKey, session.token);
    final expiry = session.expiresAt;
    if (expiry == null) {
      await _store.delete(_expiryKey);
    } else {
      await _store.write(_expiryKey, expiry.toIso8601String());
    }
  }

  @override
  Future<void> clear() async {
    await _store.delete(_tokenKey);
    await _store.delete(_expiryKey);
  }
}

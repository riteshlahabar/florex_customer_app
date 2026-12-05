import '../../../core/json/json_reader.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/token_refresher.dart';
import '../../../core/storage/session_store.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

class AuthRepositoryImpl implements AuthRepository, ProfileRepository {
  AuthRepositoryImpl({
    required this._api,
    required this._sessions,
    required this._refresher,
    this._clock = DateTime.now,
  });

  /// Refresh when less than this is left on the token.
  static const refreshWindow = Duration(days: 3);

  final ApiClient _api;
  final SessionStore _sessions;
  final TokenRefresher _refresher;
  final DateTime Function() _clock;

  @override
  Future<User> signIn(String firebaseIdToken, {String? name}) async {
    final data = (await _api.post('/auth/firebase', body: {
      'id_token': firebaseIdToken,
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    }))
        .object;
    final expiry = data['expires_at_iso'];
    await _sessions.save(StoredSession(
      token: data.str('token'),
      expiresAt: expiry is String ? DateTime.tryParse(expiry) : null,
    ));
    return User.fromJson(data.obj('user'));
  }

  @override
  Future<void> signOut({String? deviceToken}) async {
    try {
      await _api.post('/auth/logout', body: {'device_token': ?deviceToken});
    } finally {
      await _sessions.clear();
    }
  }

  @override
  Future<bool> hasSession() async => await _sessions.read() != null;

  @override
  Future<void> refreshIfExpiringSoon() async {
    final session = await _sessions.read();
    if (session != null && session.expiresWithin(refreshWindow, _clock())) {
      await _refresher.refresh();
    }
  }

  @override
  Future<User> me() async => User.fromJson((await _api.get('/me')).object);

  @override
  Future<User> update({required String name, String? email}) async => User.fromJson(
        (await _api.patch('/me', body: {'name': name.trim(), 'email': email?.trim()})).object,
      );
}

import '../../../core/json/json_reader.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/token_refresher.dart';
import '../../../core/storage/session_store.dart';
import '../domain/auth_repository.dart';
import '../domain/otp_challenge.dart';
import '../domain/sign_in_mode.dart';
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
  Future<OtpChallenge> requestOtp(String email) async =>
      OtpChallenge.fromJson((await _api.post('/auth/otp/send', body: {'email': email.trim()})).object);

  @override
  Future<User> verifyOtp({required String email, required String code, required SignInMode mode, String? name}) async {
    final data = (await _api.post(
      '/auth/otp/verify',
      body: {
        'email': email.trim(),
        'code': code.trim(),
        'mode': mode.apiValue,
        // A login never sends a name: the server ignores it there anyway.
        if (mode == SignInMode.signup && name != null && name.trim().isNotEmpty) 'name': name.trim(),
      },
    )).object;

    final expiry = data['expires_at_iso'];
    await _sessions.save(
      StoredSession(token: data.str('token'), expiresAt: expiry is String ? DateTime.tryParse(expiry) : null),
    );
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

  /// `email` is deliberately not sent: the server ignores it, and the identity
  /// only moves when a code sent to the new address proves ownership.
  @override
  Future<User> update({required String name, String? phone}) async =>
      User.fromJson((await _api.patch('/me', body: {'name': name.trim(), 'phone': phone?.trim()})).object);
}

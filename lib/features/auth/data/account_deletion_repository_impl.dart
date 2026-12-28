import '../../../core/network/api_client.dart';
import '../../../core/storage/session_store.dart';
import '../domain/auth_repository.dart';
import '../domain/otp_challenge.dart';

/// `POST /me/deletion/code`, then `POST /me/deletion` with the code. Neither
/// names an account or a number: the server takes both from the token.
class AccountDeletionRepositoryImpl implements AccountDeletionRepository {
  AccountDeletionRepositoryImpl({required this._api, required this._sessions});

  final ApiClient _api;
  final SessionStore _sessions;

  @override
  Future<OtpChallenge> requestDeletionCode() async =>
      OtpChallenge.fromJson((await _api.post('/me/deletion/code')).object);

  @override
  Future<void> deleteAccount(String code) async {
    await _api.post('/me/deletion', body: {'code': code.trim()});
    await _sessions.clear();
  }
}

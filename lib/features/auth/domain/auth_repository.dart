import 'otp_challenge.dart';
import 'profile_photo.dart';
import 'sign_in_mode.dart';
import 'user.dart';

/// Signing in and out.
///
/// Sign-in is two calls: ask FLOREX to email a one-time code, then send the
/// code back. The app never holds a password and never sends anything else as
/// identity - the server issues a session for the address the *verified* code
/// was issued against.
abstract interface class AuthRepository {
  /// Asks FLOREX to email a code to [email].
  ///
  /// Answers the same way whether or not the address has an account, so this
  /// cannot be used to find out who is a customer. Login and sign-up both
  /// start here.
  Future<OtpChallenge> requestOtp(String email);

  /// Exchanges a code for a session. [mode] says login or sign-up; [name] is
  /// sent for a sign-up only, and a returning customer keeps the name they
  /// have. A login with no account throws `ACCOUNT_NOT_FOUND`.
  Future<User> verifyOtp({required String email, required String code, required SignInMode mode, String? name});

  /// Revokes the session server-side (best effort) and always clears it locally.
  Future<void> signOut({String? deviceToken});

  Future<bool> hasSession();

  /// Rotates the token when it is close to expiry, so an active customer is
  /// never signed out mid-session.
  Future<void> refreshIfExpiringSoon();
}

/// The signed-in customer's profile.
abstract interface class ProfileRepository {
  Future<User> me();

  /// Name and optional contact number. The email address is the identity and
  /// is deliberately not editable here.
  Future<User> update({required String name, String? phone});
}

/// The profile photo. Both calls answer with the updated customer.
abstract interface class AvatarRepository {
  Future<User> uploadAvatar(PickedPhoto photo);

  Future<User> removeAvatar();
}

import 'business_details.dart';
import 'otp_challenge.dart';
import 'profile_photo.dart';
import 'sign_up_details.dart';
import 'user.dart';

/// Signing in and out.
///
/// Sign-in is two calls: ask FLOREX to send a one-time code on WhatsApp, then
/// send the code back. The app never holds a password: the server issues a
/// session for the number the *verified* code was issued against.
abstract interface class AuthRepository {
  /// Asks FLOREX to send a code to [phone] on WhatsApp.
  ///
  /// Answers the same way whether or not the number has an account, so this
  /// cannot be used to find out who is a customer.
  Future<OtpChallenge> requestOtp(String phone);

  /// Exchanges a code for a session: a sign-up when [signUp] is given, else a
  /// login. A login with no account throws `ACCOUNT_NOT_FOUND`; a sign-up on a
  /// number that has one signs in and keeps its record.
  Future<User> verifyOtp({required String phone, required String code, SignUpDetails? signUp});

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

  /// Name and email. [business] only while FLOREX asks for more information;
  /// the mobile number is the identity and never changes here.
  Future<User> update({required String name, required String email, BusinessDetails? business});
}

/// The profile photo. Both calls answer with the updated customer.
abstract interface class AvatarRepository {
  Future<User> uploadAvatar(PickedPhoto photo);

  Future<User> removeAvatar();
}

/// Deleting the signed-in customer's own account.
abstract interface class AccountDeletionRepository {
  /// Sends a code on WhatsApp to the account's number. Refused with
  /// `ACCOUNT_HAS_OPEN_ORDERS` while an order or a refund is open.
  Future<OtpChallenge> requestDeletionCode();

  /// Deletes the account and forgets the session on this device.
  Future<void> deleteAccount(String code);
}

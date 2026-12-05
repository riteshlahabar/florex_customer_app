import 'user.dart';

/// Signing in and out. The app never sends a phone number as identity: only
/// the Firebase ID token, whose verified claims the server reads.
abstract interface class AuthRepository {
  /// Exchanges a Firebase ID token for a session. [name] is used for a
  /// first-time customer only.
  Future<User> signIn(String firebaseIdToken, {String? name});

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
  Future<User> update({required String name, String? email});
}

/// What the customer chose: log in to an account they have, or create one.
///
/// Mirrors `Customers\Enums\SignInMode` on the backend. Login asks for the
/// code only; sign-up also sends a name. A login for an address with no
/// account answers `ACCOUNT_NOT_FOUND` and leaves the code live, so the screen
/// asks for a name and retries as a sign-up with the same code.
enum SignInMode {
  login('login'),
  signup('signup');

  const SignInMode(this.apiValue);

  /// The `mode` value `/auth/otp/verify` expects.
  final String apiValue;
}

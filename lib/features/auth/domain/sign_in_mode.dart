/// What the customer chose: log in to an account they have, or create one.
///
/// Mirrors `Customers\Enums\SignInMode` on the backend. Login asks for the
/// code only; sign-up also sends the sign-up details.
enum SignInMode {
  login('login'),
  signup('signup');

  const SignInMode(this.apiValue);

  /// The `mode` value `/auth/otp/verify` expects.
  final String apiValue;
}

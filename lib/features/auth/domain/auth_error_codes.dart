/// The sign-in failures worth telling apart, as the API's stable `error.code`
/// strings. Mirrors `App\Support\Api\ErrorCode` on the backend.
///
/// Declared in the feature because only sign-in switches on them: the screens
/// match on `BusinessRuleFailure.code`, never on a message, since messages are
/// admin-editable copy.
abstract final class AuthErrorCodes {
  /// Wrong code, no live code, or a code issued for another address. One code
  /// for all three on purpose - saying "no code was sent to that address"
  /// would answer a question nobody signing in should be able to ask.
  static const otpInvalid = 'OTP_INVALID';

  /// Right code, too late. The customer needs a new one, not another look.
  static const otpExpired = 'OTP_EXPIRED';

  /// Too many wrong guesses; that code is finished.
  static const otpAttemptsExceeded = 'OTP_ATTEMPTS_EXCEEDED';

  /// A code was emailed to this address moments ago. The envelope carries
  /// `retry_after` in seconds.
  static const otpThrottled = 'OTP_THROTTLED';

  /// FLOREX could not hand the email to the mail server - a mail settings
  /// problem, not something the customer can fix by retyping.
  static const otpSendFailed = 'OTP_SEND_FAILED';

  /// An admin has disabled this account.
  static const customerDisabled = 'CUSTOMER_DISABLED';

  /// Login with a right code for an address that has no account. The code is
  /// still live: ask for a name and verify again as a sign-up.
  static const accountNotFound = 'ACCOUNT_NOT_FOUND';

  /// The three that mean "this code is dead, ask for another one".
  static const needsNewCode = {otpExpired, otpAttemptsExceeded};
}

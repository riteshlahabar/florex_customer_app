/// The sign-in failures worth telling apart, as the API's stable `error.code`
/// strings. Mirrors `App\Support\Api\ErrorCode` on the backend.
///
/// Declared in the feature because only sign-in switches on them, never on a
/// message, since messages are admin-editable copy. A failure that belongs to
/// a field (`EMAIL_IN_USE`, `OTP_INVALID`) is placed by the field the server
/// names, so its code needs no entry here.
abstract final class AuthErrorCodes {
  /// Right code, too late. The customer needs a new one, not another look.
  static const otpExpired = 'OTP_EXPIRED';

  /// Too many wrong guesses; that code is finished.
  static const otpAttemptsExceeded = 'OTP_ATTEMPTS_EXCEEDED';

  /// WhatsApp would not take the message. The server names the phone field,
  /// but retyping the number cannot help: trying again can.
  static const otpSendFailed = 'OTP_SEND_FAILED';

  /// Login with a right code for a number that has no account. The code is
  /// still live: ask for the sign-up details and verify again as a sign-up.
  static const accountNotFound = 'ACCOUNT_NOT_FOUND';

  /// The two that mean "this code is dead, ask for another one".
  static const needsNewCode = {otpExpired, otpAttemptsExceeded};
}

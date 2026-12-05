import '../../../core/error/failure.dart';

/// Sends the OTP and turns the typed code into a Firebase ID token. The
/// Firebase implementation is added with the project config; the backend
/// verifies every token whatever the app does.
abstract interface class PhoneAuthProvider {
  /// [phone] is a 10-digit Indian mobile number.
  Future<void> sendCode(String phone);

  /// Returns the Firebase ID token for the code the customer typed.
  Future<String> verifyCode(String code);
}

/// Bound until Firebase is configured: every attempt says sign-in is not live.
class UnconfiguredPhoneAuth implements PhoneAuthProvider {
  const UnconfiguredPhoneAuth();

  static const _failure = ServiceUnavailableFailure('Phone sign-in is not available yet.');

  @override
  Future<void> sendCode(String phone) async => throw _failure;

  @override
  Future<String> verifyCode(String code) async => throw _failure;
}

/// Debug builds only, against a local backend with FIREBASE_LOCAL_FAKE=true:
/// the code is 123456. The backend refuses these tokens in any environment
/// other than `local`, and the provider never binds this in release builds.
class LocalDevPhoneAuth implements PhoneAuthProvider {
  String? _phone;

  @override
  Future<void> sendCode(String phone) async => _phone = phone;

  @override
  Future<String> verifyCode(String code) async {
    final phone = _phone;
    if (phone == null) throw const ValidationFailure('Request a code first.');
    return 'local-otp-dev-token:$phone:$code';
  }
}

import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import '../domain/auth_error_codes.dart';
import '../domain/customer_fields.dart';
import '../domain/sign_in_mode.dart';
import '../domain/sign_up_details.dart';

/// The mobile number (and, for a sign-up, the details), then the code.
enum OtpStep { enterDetails, enterCode, done }

@immutable
class OtpState {
  const OtpState({
    required this.mode,
    this.step = OtpStep.enterDetails,
    this.phone,
    this.signUp,
    this.isNewNumber = false,
    this.hasLiveCode = false,
    this.heldCode,
    this.codeLength = 6,
    this.expiresIn = const Duration(minutes: 10),
    this.resendIn = 0,
    this.isBusy = false,
    this.failure,
  });

  final OtpStep step;

  /// What the customer chose; a login becomes a sign-up when the number turns
  /// out to have no account.
  final SignInMode mode;

  /// The 10-digit number the current code was sent to. Held here rather than
  /// in a field on the code step: a code only proves anything against the
  /// number it was sent to.
  final String? phone;

  /// Sent with the code of a sign-up.
  final SignUpDetails? signUp;

  /// A login found no account for [phone].
  final bool isNewNumber;

  /// A code was sent to [phone] and the server has not called it dead.
  final bool hasLiveCode;

  /// A typed code the server left live while it refused the sign-up details.
  /// It is sent again with the corrected ones, not asked for twice.
  final String? heldCode;

  /// From the server, because the admin can change it (4-8).
  final int codeLength;
  final Duration expiresIn;

  /// Seconds until another code may be asked for. Zero means "now".
  final int resendIn;

  final bool isBusy;
  final Failure? failure;

  bool get isSignUp => mode == SignInMode.signup;

  bool get canResend => resendIn == 0 && !isBusy;

  /// The code in hand is dead and only a new one will do. The screen offers a
  /// resend instead of a retry.
  bool get needsNewCode => step == OtpStep.enterCode && !hasLiveCode;

  /// The server's message for [field], for inline display.
  String? fieldError(String field) => _isSendFailure ? null : failure?.messageFor(field);

  /// A failure no field on this step can show.
  Failure? get formFailure {
    final fields = step == OtpStep.enterCode
        ? const {CustomerFields.code}
        : {CustomerFields.phone, if (isSignUp) ...CustomerFields.signUp};
    return fields.any((field) => fieldError(field) != null) ? null : failure;
  }

  bool get _isSendFailure => switch (failure) {
    BusinessRuleFailure(code: AuthErrorCodes.otpSendFailed) => true,
    _ => false,
  };

  /// Omitting [failure] clears it: every action starts from a clean slate.
  /// [heldCode] is a function so it can be cleared too.
  OtpState copyWith({
    OtpStep? step,
    SignInMode? mode,
    String? phone,
    SignUpDetails? signUp,
    bool? isNewNumber,
    bool? hasLiveCode,
    String? Function()? heldCode,
    int? codeLength,
    Duration? expiresIn,
    int? resendIn,
    bool? isBusy,
    Failure? failure,
  }) => OtpState(
    step: step ?? this.step,
    mode: mode ?? this.mode,
    phone: phone ?? this.phone,
    signUp: signUp ?? this.signUp,
    isNewNumber: isNewNumber ?? this.isNewNumber,
    hasLiveCode: hasLiveCode ?? this.hasLiveCode,
    heldCode: heldCode == null ? this.heldCode : heldCode(),
    codeLength: codeLength ?? this.codeLength,
    expiresIn: expiresIn ?? this.expiresIn,
    resendIn: resendIn ?? this.resendIn,
    isBusy: isBusy ?? this.isBusy,
    failure: failure,
  );
}

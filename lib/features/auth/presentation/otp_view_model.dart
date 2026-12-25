import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/types/mobile_number.dart';
import '../domain/auth_error_codes.dart';
import '../domain/customer_fields.dart';
import '../domain/sign_in_mode.dart';
import '../domain/sign_up_details.dart';
import 'auth_providers.dart';
import 'otp_state.dart';
import 'session_view_model.dart';

/// Signing in or up by mobile number and WhatsApp code, in one view-model so
/// the steps share the number, the details and the resend cooldown.
///
/// Local validation is for quick feedback only - the server validates again,
/// and its per-field messages win. Everything that protects the code (its hash,
/// its single use, the attempt cap, the cooldown) lives on the server.
class OtpViewModel extends Notifier<OtpState> {
  OtpViewModel(this.initialMode);

  /// Login or sign-up, as the customer chose.
  final SignInMode initialMode;

  Timer? _ticker;

  @override
  OtpState build() {
    ref.onDispose(_stopTicker);
    return OtpState(mode: initialMode);
  }

  /// Step one: the number, and for a sign-up the details.
  ///
  /// Asks for a code, unless one sent to this number is still good: then only
  /// the details were corrected, and the server would refuse a second code.
  Future<void> submitDetails(String typedPhone, {SignUpDetails? signUp}) async {
    if (state.isBusy) return;
    if (!MobileNumber.isValid(typedPhone)) {
      return _refuse(CustomerFields.phone, 'Enter a valid 10-digit Indian mobile number.');
    }

    final phone = MobileNumber.normalise(typedPhone);
    state = state.copyWith(signUp: signUp);
    if (phone != state.phone || !state.hasLiveCode) return _send(phone);
    if (state.heldCode case final String code) return _verify(code);
    state = state.copyWith(step: OtpStep.enterCode);
  }

  /// Another code for the same number.
  Future<void> resend() async {
    final phone = state.phone;
    if (phone != null && state.canResend) await _send(phone);
  }

  /// Step two: send the code back and take the session.
  Future<void> verify(String typedCode) async {
    if (state.isBusy) return;
    if (state.phone == null) return editDetails();

    final code = typedCode.trim();
    if (code.length != state.codeLength || int.tryParse(code) == null) {
      return _refuse(CustomerFields.code, 'Enter the ${state.codeLength}-digit code we sent on WhatsApp.');
    }
    await _verify(code);
  }

  /// Back to the number and the details, which keep what was typed.
  void editDetails() => state = state.copyWith(step: OtpStep.enterDetails);

  /// Starts again as the customer first chose: a login that had become a
  /// sign-up is a login once more.
  void restart() {
    _stopTicker();
    state = OtpState(mode: initialMode);
  }

  Future<void> _send(String phone) async {
    state = state.copyWith(isBusy: true);
    try {
      final challenge = await ref.read(authRepositoryProvider).requestOtp(phone);
      if (!ref.mounted) return;
      state = state.copyWith(
        step: OtpStep.enterCode,
        phone: phone,
        hasLiveCode: true,
        heldCode: () => null,
        codeLength: challenge.codeLength,
        expiresIn: challenge.expiresIn,
        isBusy: false,
      );
      _startCooldown(challenge.resendIn);
    } catch (error) {
      if (!ref.mounted) return;
      final failure = const ErrorMapper().map(error);
      // A code that could not be delivered also retired the one before it.
      final isRetired = phone == state.phone && _codeOf(failure) == AuthErrorCodes.otpSendFailed;
      state = state.copyWith(isBusy: false, failure: failure, hasLiveCode: isRetired ? false : null);
      _coolDownAfter(failure);
    }
  }

  Future<void> _verify(String code) async {
    state = state.copyWith(isBusy: true);
    try {
      await ref
          .read(sessionViewModelProvider.notifier)
          .signIn(phone: state.phone!, code: code, signUp: state.isSignUp ? state.signUp : null);
      if (ref.mounted) state = state.copyWith(step: OtpStep.done, isBusy: false);
    } catch (error) {
      if (ref.mounted) _verifyRefused(const ErrorMapper().map(error), code);
    }
  }

  /// Puts the customer on the step the refusal is about.
  void _verifyRefused(Failure failure, String code) {
    final errorCode = _codeOf(failure);
    if (errorCode == AuthErrorCodes.accountNotFound) {
      // Not a mistake to correct: the sign-up details are simply needed now.
      state = state.copyWith(
        step: OtpStep.enterDetails,
        mode: SignInMode.signup,
        isNewNumber: true,
        heldCode: () => code,
        isBusy: false,
      );
      return;
    }

    if ({CustomerFields.phone, ...CustomerFields.signUp}.any((field) => failure.messageFor(field) != null)) {
      state = state.copyWith(step: OtpStep.enterDetails, heldCode: () => code, isBusy: false, failure: failure);
    } else if (failure.messageFor(CustomerFields.code) != null || AuthErrorCodes.needsNewCode.contains(errorCode)) {
      state = state.copyWith(
        step: OtpStep.enterCode,
        hasLiveCode: !AuthErrorCodes.needsNewCode.contains(errorCode),
        heldCode: () => null,
        isBusy: false,
        failure: failure,
      );
    } else {
      state = state.copyWith(isBusy: false, failure: failure);
      _coolDownAfter(failure);
    }
  }

  void _refuse(String field, String message) => state = state.copyWith(
    failure: ValidationFailure(message, fieldErrors: {
      field: [message],
    }),
  );

  static String? _codeOf(Failure failure) => failure is BusinessRuleFailure ? failure.code : null;

  /// A refused send carries the wait with it: the server's `retry_after`, or a
  /// bare 429 from the route limiter. Either way the resend button stays down
  /// for exactly that long.
  void _coolDownAfter(Failure failure) {
    if (failure is RateLimitedFailure) _startCooldown(failure.retryAfter ?? const Duration(seconds: 60));
  }

  /// Counts the resend cooldown down once a second. A courtesy, not a guard:
  /// the server refuses an early resend regardless.
  ///
  /// Every write here carries the current failure forward: a tick must not
  /// erase the message that started the cooldown.
  void _startCooldown(Duration cooldown) {
    _stopTicker();
    _setResendIn(cooldown.inSeconds);
    if (cooldown.inSeconds <= 0) return;

    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = state.resendIn - 1;
      if (left <= 0) _stopTicker();
      _setResendIn(left);
    });
  }

  void _setResendIn(int seconds) {
    state = state.copyWith(resendIn: seconds < 0 ? 0 : seconds, failure: state.failure);
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }
}

final otpViewModelProvider =
    NotifierProvider.autoDispose.family<OtpViewModel, OtpState, SignInMode>(OtpViewModel.new);

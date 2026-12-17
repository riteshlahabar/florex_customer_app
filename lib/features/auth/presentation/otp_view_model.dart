import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../domain/auth_error_codes.dart';
import '../domain/sign_in_mode.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

enum OtpStep { enterEmail, enterCode, done }

@immutable
class OtpState {
  const OtpState({
    this.step = OtpStep.enterEmail,
    this.mode = SignInMode.login,
    this.email,
    this.name,
    this.askName = false,
    this.codeLength = 6,
    this.expiresIn = const Duration(minutes: 10),
    this.resendIn = 0,
    this.isBusy = false,
    this.failure,
  });

  final OtpStep step;

  /// Login or sign-up, as the customer chose on the address step.
  final SignInMode mode;

  /// The address the current code was emailed to. Held here rather than in a
  /// form field on the code screen: a code only proves anything against the
  /// address it was sent to, so an editable one would prove nothing.
  final String? email;

  /// The name given on the sign-up address step; sent with the code.
  final String? name;

  /// A login found no account for [email]: the code step now asks for a name
  /// and the same code signs up.
  final bool askName;

  /// From the server, because the admin can change it (4-8).
  final int codeLength;
  final Duration expiresIn;

  /// Seconds until another code may be asked for. Zero means "now".
  final int resendIn;

  final bool isBusy;
  final Failure? failure;

  bool get canResend => resendIn == 0 && !isBusy;

  /// True when the code in hand is dead and only a new one will do - expired,
  /// or out of attempts. The screen offers a resend instead of a retry.
  bool get needsNewCode =>
      failure is BusinessRuleFailure && AuthErrorCodes.needsNewCode.contains((failure! as BusinessRuleFailure).code);

  /// The per-field message the server sent, for inline display.
  String? fieldError(String field) => switch (failure) {
    final ValidationFailure validation => validation.firstErrorFor(field),
    final BusinessRuleFailure rule => rule.fieldErrors[field]?.firstOrNull,
    _ => null,
  };

  OtpState copyWith({
    OtpStep? step,
    SignInMode? mode,
    String? email,
    String? name,
    bool? askName,
    int? codeLength,
    Duration? expiresIn,
    int? resendIn,
    bool? isBusy,
    Failure? failure,
  }) => OtpState(
    step: step ?? this.step,
    mode: mode ?? this.mode,
    email: email ?? this.email,
    name: name ?? this.name,
    askName: askName ?? this.askName,
    codeLength: codeLength ?? this.codeLength,
    expiresIn: expiresIn ?? this.expiresIn,
    resendIn: resendIn ?? this.resendIn,
    isBusy: isBusy ?? this.isBusy,
    // Omitting `failure` clears it: every action starts from a clean slate.
    failure: failure,
  );
}

/// The address-then-code sign-in, in one view-model so the two steps share the
/// address and the resend cooldown.
///
/// Local validation is for quick feedback only - the server validates again,
/// and its per-field messages win (see [OtpState.fieldError]). Everything that
/// actually protects the code (its hash, its single use, the attempt cap, the
/// cooldown) lives on the server; nothing here is a security boundary.
class OtpViewModel extends Notifier<OtpState> {
  /// Deliberately loose: the server is the authority on what it will accept,
  /// and a clever client-side pattern only rejects addresses that work.
  static final _email = RegExp(r'^[^@\s]+@[^@\s.]+\.[^@\s]{2,}$');

  Timer? _ticker;

  @override
  OtpState build() {
    ref.onDispose(_stopTicker);
    return const OtpState();
  }

  /// Step one: ask FLOREX to email a code. A sign-up carries the [name] the
  /// customer gave; a login never asks for one.
  Future<void> sendCode(String rawEmail, {SignInMode mode = SignInMode.login, String? name}) async {
    final email = rawEmail.trim();
    final trimmedName = name?.trim() ?? '';
    if (mode == SignInMode.signup && trimmedName.isEmpty) {
      state = state.copyWith(
        failure: const ValidationFailure(
          'Please enter your name.',
          fieldErrors: {
            'name': ['Please enter your name.'],
          },
        ),
      );
      return;
    }

    if (!_email.hasMatch(email)) {
      state = state.copyWith(
        failure: const ValidationFailure(
          'Enter a valid email address.',
          fieldErrors: {
            'email': ['Enter a valid email address.'],
          },
        ),
      );
      return;
    }

    await _busy(() async {
      final challenge = await ref.read(authRepositoryProvider).requestOtp(email);
      state = state.copyWith(
        step: OtpStep.enterCode,
        mode: mode,
        email: email,
        name: mode == SignInMode.signup ? trimmedName : null,
        codeLength: challenge.codeLength,
        expiresIn: challenge.expiresIn,
      );
      _startCooldown(challenge.resendIn);
    });
  }

  /// Another code for the same address.
  Future<void> resend() async {
    final email = state.email;
    if (email == null || !state.canResend) return;

    await _busy(() async {
      final challenge = await ref.read(authRepositoryProvider).requestOtp(email);
      state = state.copyWith(codeLength: challenge.codeLength, expiresIn: challenge.expiresIn);
      _startCooldown(challenge.resendIn);
    });
  }

  /// Step two: send the code back and take the session.
  ///
  /// [name] is read only when a login has just found no account ([OtpState.askName]):
  /// giving it turns this into a sign-up with the same code.
  Future<void> verify(String rawCode, {String? name}) async {
    final email = state.email;
    if (email == null) {
      // The address is gone - the only honest move is to start again.
      restart();
      return;
    }

    final code = rawCode.trim();
    if (code.length != state.codeLength || int.tryParse(code) == null) {
      final message = 'Enter the ${state.codeLength}-digit code we emailed you.';
      state = state.copyWith(
        failure: ValidationFailure(
          message,
          fieldErrors: {
            'code': [message],
          },
        ),
      );
      return;
    }

    final typedName = state.askName ? (name?.trim() ?? '') : '';
    final mode = typedName.isNotEmpty ? SignInMode.signup : state.mode;

    await _busy(() async {
      await ref
          .read(sessionViewModelProvider.notifier)
          .signIn(email: email, code: code, mode: mode, name: typedName.isNotEmpty ? typedName : state.name);

      // SessionViewModel swallows the throw into its own AsyncValue, so the
      // failure has to be re-raised here or a refused code would look like a
      // successful sign-in.
      final session = ref.read(sessionViewModelProvider);
      if (session.hasError) throw session.error!;

      state = state.copyWith(step: OtpStep.done);
    });
  }

  /// Back to the address step ("use a different email address").
  void restart() {
    _stopTicker();
    state = const OtpState();
  }

  /// Clears the error without losing the step, for when the customer starts
  /// typing again.
  void clearFailure() => state = state.copyWith();

  Future<void> _busy(Future<void> Function() action) async {
    state = state.copyWith(isBusy: true);
    try {
      await action();
      state = state.copyWith(isBusy: false);
    } catch (error) {
      final failure = const ErrorMapper().map(error);
      final noAccount = failure is BusinessRuleFailure && failure.code == AuthErrorCodes.accountNotFound;
      state = state.copyWith(isBusy: false, failure: failure, askName: noAccount ? true : null);

      /*
       | A refused send carries the wait with it: the server maps
       | OTP_THROTTLED's `retry_after` onto RateLimitedFailure, and a bare 429
       | from the route limiter arrives the same way. Either way the resend
       | button has to stay down for exactly as long as the server says.
       */
      if (failure is RateLimitedFailure) {
        _startCooldown(failure.retryAfter ?? const Duration(seconds: 60));
      }
    }
  }

  /// Counts the resend cooldown down once a second.
  ///
  /// The countdown is a courtesy, not a guard - `SendEmailOtpAction` refuses an
  /// early resend regardless, so a customer who kills the timer gains nothing.
  ///
  /// Every write here carries the current failure forward: `copyWith` clears
  /// the failure when it is not passed, and a tick must not erase the message
  /// that started the cooldown in the first place.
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

final otpViewModelProvider = NotifierProvider.autoDispose<OtpViewModel, OtpState>(OtpViewModel.new);

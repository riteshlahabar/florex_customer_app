import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../domain/auth_error_codes.dart';
import '../domain/customer_fields.dart';
import 'account_deletion_state.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

/// Deleting the signed-in customer's account: a code on WhatsApp to the
/// account's own number, then the code back. The server decides whether the
/// account may go, and what is erased.
class AccountDeletionViewModel extends Notifier<AccountDeletionState> {
  Timer? _ticker;

  @override
  AccountDeletionState build() {
    ref.onDispose(_stopTicker);
    return const AccountDeletionState();
  }

  /// The first code, or another one.
  Future<void> sendCode() async {
    if (!state.canSendCode) return;
    state = state.copyWith(isBusy: true);
    try {
      final challenge = await ref.read(accountDeletionRepositoryProvider).requestDeletionCode();
      if (!ref.mounted) return;
      state = state.copyWith(
        isCodeSent: true,
        hasLiveCode: true,
        codeLength: challenge.codeLength,
        expiresIn: challenge.expiresIn,
        isBusy: false,
      );
      _startCooldown(challenge.resendIn);
    } catch (error) {
      if (ref.mounted) _refused(const ErrorMapper().map(error));
    }
  }

  /// Deletes the account and ends the session. True once it is gone.
  Future<bool> delete(String typedCode) async {
    if (!state.canDelete) return false;

    final code = typedCode.trim();
    if (code.length != state.codeLength || int.tryParse(code) == null) {
      final message = 'Enter the ${state.codeLength}-digit code we sent on WhatsApp.';
      state = state.copyWith(
        failure: ValidationFailure(message, fieldErrors: {
          CustomerFields.code: [message],
        }),
      );
      return false;
    }

    // Read first: the screen may be gone by the time the server answers.
    final session = ref.read(sessionViewModelProvider.notifier);
    state = state.copyWith(isBusy: true);
    try {
      await ref.read(accountDeletionRepositoryProvider).deleteAccount(code);
    } catch (error) {
      if (ref.mounted) _refused(const ErrorMapper().map(error));
      return false;
    }
    session.accountDeleted();
    return true;
  }

  void _refused(Failure failure) {
    final code = failure is BusinessRuleFailure ? failure.code : null;
    // A code that could not be delivered also retired the one before it.
    final isDead = code == AuthErrorCodes.otpSendFailed || AuthErrorCodes.needsNewCode.contains(code);
    state = state.copyWith(isBusy: false, hasLiveCode: isDead ? false : null, failure: failure);
    if (failure is RateLimitedFailure) _startCooldown(failure.retryAfter ?? const Duration(seconds: 60));
  }

  /// Counts down once a second. A courtesy: the server refuses an early resend
  /// regardless. A tick carries the message on screen forward.
  void _startCooldown(Duration cooldown) {
    _stopTicker();
    _setResendIn(cooldown.inSeconds);
    if (cooldown.inSeconds <= 0) return;

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = state.resendIn - 1;
      if (left <= 0) _stopTicker();
      _setResendIn(left);
    });
  }

  void _setResendIn(int seconds) =>
      state = state.copyWith(resendIn: seconds < 0 ? 0 : seconds, failure: state.failure);

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }
}

final accountDeletionViewModelProvider =
    NotifierProvider.autoDispose<AccountDeletionViewModel, AccountDeletionState>(AccountDeletionViewModel.new);

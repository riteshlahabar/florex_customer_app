import 'package:flutter/foundation.dart';

import '../../../core/error/error_code.dart';
import '../../../core/error/failure.dart';
import '../domain/customer_fields.dart';

@immutable
class AccountDeletionState {
  const AccountDeletionState({
    this.isCodeSent = false,
    this.hasLiveCode = false,
    this.codeLength = 6,
    this.expiresIn = const Duration(minutes: 10),
    this.resendIn = 0,
    this.isBusy = false,
    this.failure,
  });

  /// The screen asks for the code from here on.
  final bool isCodeSent;

  /// The server has not called the last code dead.
  final bool hasLiveCode;

  /// From the server, because the admin can change it (4-8).
  final int codeLength;
  final Duration expiresIn;

  /// Seconds until another code may be asked for. Zero means "now".
  final int resendIn;

  final bool isBusy;
  final Failure? failure;

  bool get canSendCode => resendIn == 0 && !isBusy;

  bool get canDelete => isCodeSent && hasLiveCode && !isBusy;

  /// The server's message about the code, for inline display.
  String? get codeError => isCodeSent ? failure?.messageFor(CustomerFields.code) : null;

  /// A failure the code field cannot show.
  Failure? get formFailure => codeError == null ? failure : null;

  /// Refused because an order or a refund is not finished.
  bool get hasOpenOrders => switch (failure) {
    BusinessRuleFailure(code: ErrorCode.accountHasOpenOrders) => true,
    _ => false,
  };

  /// Omitting [failure] clears it: every action starts from a clean slate.
  AccountDeletionState copyWith({
    bool? isCodeSent,
    bool? hasLiveCode,
    int? codeLength,
    Duration? expiresIn,
    int? resendIn,
    bool? isBusy,
    Failure? failure,
  }) => AccountDeletionState(
    isCodeSent: isCodeSent ?? this.isCodeSent,
    hasLiveCode: hasLiveCode ?? this.hasLiveCode,
    codeLength: codeLength ?? this.codeLength,
    expiresIn: expiresIn ?? this.expiresIn,
    resendIn: resendIn ?? this.resendIn,
    isBusy: isBusy ?? this.isBusy,
    failure: failure,
  );
}

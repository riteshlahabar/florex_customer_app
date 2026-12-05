import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

enum OtpStep { enterPhone, enterCode, done }

@immutable
class OtpState {
  const OtpState({this.step = OtpStep.enterPhone, this.phone, this.isBusy = false, this.failure});

  final OtpStep step;
  final String? phone;
  final bool isBusy;
  final Failure? failure;

  OtpState copyWith({OtpStep? step, String? phone, bool? isBusy, Failure? failure}) =>
      OtpState(step: step ?? this.step, phone: phone ?? this.phone, isBusy: isBusy ?? this.isBusy, failure: failure);
}

/// The phone-then-code sign-in screen. Validates input locally for quick
/// feedback; the server validates again.
class OtpViewModel extends Notifier<OtpState> {
  static final _phone = RegExp(r'^[6-9]\d{9}$');
  static final _code = RegExp(r'^\d{6}$');

  @override
  OtpState build() => const OtpState();

  Future<void> sendCode(String rawPhone) async {
    final phone = rawPhone.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^91(?=\d{10}$)'), '');
    if (!_phone.hasMatch(phone)) {
      state = state.copyWith(failure: const ValidationFailure('Enter a valid 10-digit mobile number.', fieldErrors: {
        'phone': ['Enter a valid 10-digit mobile number.'],
      }));
      return;
    }
    await _busy(() async {
      await ref.read(phoneAuthProvider).sendCode(phone);
      state = state.copyWith(step: OtpStep.enterCode, phone: phone);
    });
  }

  Future<void> verify(String code, {String? name}) async {
    if (!_code.hasMatch(code.trim())) {
      state = state.copyWith(failure: const ValidationFailure('Enter the 6-digit code.', fieldErrors: {
        'code': ['Enter the 6-digit code.'],
      }));
      return;
    }
    await _busy(() async {
      final idToken = await ref.read(phoneAuthProvider).verifyCode(code.trim());
      await ref.read(sessionViewModelProvider.notifier).signIn(idToken, name: name);
      final session = ref.read(sessionViewModelProvider);
      if (session.hasError) throw session.error!;
      state = state.copyWith(step: OtpStep.done);
    });
  }

  /// Back to the phone step ("use a different number").
  void restart() => state = const OtpState();

  Future<void> _busy(Future<void> Function() action) async {
    state = state.copyWith(isBusy: true);
    try {
      await action();
      state = state.copyWith(isBusy: false);
    } catch (error) {
      state = state.copyWith(isBusy: false, failure: const ErrorMapper().map(error));
    }
  }
}

final otpViewModelProvider = NotifierProvider.autoDispose<OtpViewModel, OtpState>(OtpViewModel.new);

import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/auth/domain/auth_error_codes.dart';
import 'package:customer_florex_app/features/auth/domain/auth_repository.dart';
import 'package:customer_florex_app/features/auth/domain/business_details.dart';
import 'package:customer_florex_app/features/auth/domain/otp_challenge.dart';
import 'package:customer_florex_app/features/auth/domain/post_sign_in.dart';
import 'package:customer_florex_app/features/auth/domain/sign_in_mode.dart';
import 'package:customer_florex_app/features/auth/domain/sign_up_details.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/auth_providers.dart';
import 'package:customer_florex_app/features/auth/presentation/otp_state.dart';
import 'package:customer_florex_app/features/auth/presentation/otp_view_model.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _NoTasks extends Fake implements PostSignInTasks {
  @override
  Future<void> run() async {}
}

const _phone = '9876543210';
const _signUp = SignUpDetails(
  name: 'Asha',
  email: 'asha@example.com',
  business: BusinessDetails(type: CustomerType.individual),
);

/// Number, then code: what is asked of the server, and which step each refusal
/// leaves the customer on.
void main() {
  late _MockAuth auth;
  late ProviderContainer container;

  setUp(() {
    auth = _MockAuth();
    when(auth.hasSession).thenAnswer((_) async => false);
  });

  OtpViewModel open(SignInMode mode) {
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        postSignInTasksProvider.overrideWithValue(_NoTasks()),
      ],
    );
    container
      ..listen(sessionViewModelProvider, (_, _) {})
      ..listen(otpViewModelProvider(mode), (_, _) {});
    return container.read(otpViewModelProvider(mode).notifier);
  }

  OtpState stateOf(SignInMode mode) => container.read(otpViewModelProvider(mode));

  void stubSend({int codeLength = 6, int resendIn = 60}) => when(() => auth.requestOtp(any())).thenAnswer(
        (_) async => OtpChallenge(
          resendIn: Duration(seconds: resendIn),
          expiresIn: const Duration(minutes: 7),
          codeLength: codeLength,
        ),
      );

  When<Future<User>> onVerify() => when(
        () => auth.verifyOtp(phone: any(named: 'phone'), code: any(named: 'code'), signUp: any(named: 'signUp')),
      );

  void neverVerified() => verifyNever(
        () => auth.verifyOtp(phone: any(named: 'phone'), code: any(named: 'code'), signUp: any(named: 'signUp')),
      );

  test('the number and the code are checked before any call is made', () async {
    stubSend();
    final vm = open(SignInMode.login);

    for (final wrong in ['asha@example.com', '12345', '1234567890']) {
      await vm.submitDetails(wrong);
      expect(stateOf(SignInMode.login).fieldError('phone'), isNotNull, reason: wrong);
    }
    verifyNever(() => auth.requestOtp(any()));

    await vm.submitDetails(_phone);
    await vm.verify('12');
    expect(stateOf(SignInMode.login).fieldError('code'), isNotNull);
    expect(stateOf(SignInMode.login).step, OtpStep.enterCode);
    neverVerified();
  });

  test('verifying with no number in hand stays on the first step', () async {
    final vm = open(SignInMode.login);

    await vm.verify('123456');

    expect(stateOf(SignInMode.login).step, OtpStep.enterDetails);
    neverVerified();
  });

  test('a sent code carries the server window, and the number in its 10 digits', () async {
    stubSend(codeLength: 5, resendIn: 30);

    await open(SignInMode.login).submitDetails('+91 98765 43210');

    final state = stateOf(SignInMode.login);
    expect(state.step, OtpStep.enterCode);
    expect(state.phone, _phone);
    expect(state.codeLength, 5);
    expect(state.expiresIn, const Duration(minutes: 7));
    expect(state.resendIn, 30);
    expect(state.canResend, isFalse);
    verify(() => auth.requestOtp(_phone)).called(1);
  });

  test('the code length is the server\'s, so a 5-digit code is accepted', () async {
    stubSend(codeLength: 5);
    onVerify().thenAnswer((_) async => User.fromJson(userJson()));
    final vm = open(SignInMode.login);
    await vm.submitDetails(_phone);

    await vm.verify('123456');
    expect(stateOf(SignInMode.login).failure, isA<ValidationFailure>());

    await vm.verify('12345');
    expect(stateOf(SignInMode.login).step, OtpStep.done);
    expect(container.read(sessionViewModelProvider).value?.id, 1);
    verify(() => auth.verifyOtp(phone: _phone, code: '12345')).called(1);
  });

  test('a refused send keeps the resend button down for the server\'s wait', () async {
    when(() => auth.requestOtp(any()))
        .thenThrow(const RateLimitedFailure('Please wait.', retryAfter: Duration(seconds: 41)));

    await open(SignInMode.login).submitDetails(_phone);

    final state = stateOf(SignInMode.login);
    expect(state.resendIn, 41);
    expect(state.canResend, isFalse);
    expect(state.formFailure, isA<RateLimitedFailure>(), reason: 'the message survives the countdown');
  });

  test('a message WhatsApp refused is said above the form, not blamed on the number', () async {
    when(() => auth.requestOtp(any())).thenThrow(
      const BusinessRuleFailure(AuthErrorCodes.otpSendFailed, 'We could not send your code just now.', fieldErrors: {
        'phone': ['We could not send your code just now.'],
      }),
    );

    await open(SignInMode.login).submitDetails(_phone);

    final state = stateOf(SignInMode.login);
    expect(state.fieldError('phone'), isNull);
    expect(state.formFailure?.message, 'We could not send your code just now.');
  });

  for (final code in AuthErrorCodes.needsNewCode) {
    test('$code asks for a new code instead of another try', () async {
      stubSend(resendIn: 0);
      onVerify().thenThrow(BusinessRuleFailure(code, 'That code is finished.', fieldErrors: const {
        'code': ['That code is finished.'],
      }));
      final vm = open(SignInMode.login);
      await vm.submitDetails(_phone);
      await vm.verify('123456');

      expect(stateOf(SignInMode.login).needsNewCode, isTrue);
      expect(stateOf(SignInMode.login).fieldError('code'), 'That code is finished.');

      await vm.resend();
      expect(stateOf(SignInMode.login).needsNewCode, isFalse);
      verify(() => auth.requestOtp(_phone)).called(2);
    });
  }

  test('a wrong code can be tried again, and nobody is signed in', () async {
    stubSend();
    onVerify().thenThrow(const BusinessRuleFailure('OTP_INVALID', 'That code is not right.', fieldErrors: {
      'code': ['That code is not right.'],
    }));
    final vm = open(SignInMode.login);
    await vm.submitDetails(_phone);
    await vm.verify('000000');

    final state = stateOf(SignInMode.login);
    expect(state.fieldError('code'), 'That code is not right.');
    expect(state.needsNewCode, isFalse);
    expect(state.isBusy, isFalse);
    expect(container.read(isSignedInProvider), isFalse);
  });

  test('a disabled account is said on the code step', () async {
    stubSend();
    onVerify().thenThrow(const BusinessRuleFailure('CUSTOMER_DISABLED', 'This account has been disabled.'));
    final vm = open(SignInMode.login);
    await vm.submitDetails(_phone);
    await vm.verify('123456');

    expect(stateOf(SignInMode.login).step, OtpStep.enterCode);
    expect(stateOf(SignInMode.login).formFailure?.message, 'This account has been disabled.');
  });

  test('a login with no account becomes a sign-up with the same code', () async {
    stubSend();
    onVerify().thenThrow(const BusinessRuleFailure(AuthErrorCodes.accountNotFound, 'No account.', fieldErrors: {
      'name': ['No account.'],
    }));
    final vm = open(SignInMode.login);
    await vm.submitDetails(_phone);
    await vm.verify('123456');

    final asked = stateOf(SignInMode.login);
    expect(asked.step, OtpStep.enterDetails);
    expect(asked.isSignUp, isTrue);
    expect(asked.isNewNumber, isTrue);
    expect(asked.failure, isNull, reason: 'nothing was done wrong');

    onVerify().thenAnswer((_) async => User.fromJson(userJson()));
    await vm.submitDetails(_phone, signUp: _signUp);

    expect(stateOf(SignInMode.login).step, OtpStep.done);
    verify(() => auth.verifyOtp(phone: _phone, code: '123456', signUp: _signUp)).called(1);
    verify(() => auth.requestOtp(_phone)).called(1);
  });

  test('an email in use goes back to its field, and the corrected one needs no new code', () async {
    stubSend();
    onVerify().thenThrow(const BusinessRuleFailure('EMAIL_IN_USE', 'Already used.', fieldErrors: {
      'email': ['Already used.'],
    }));
    final vm = open(SignInMode.signup);
    await vm.submitDetails(_phone, signUp: _signUp);
    await vm.verify('123456');

    expect(stateOf(SignInMode.signup).step, OtpStep.enterDetails);
    expect(stateOf(SignInMode.signup).fieldError('email'), 'Already used.');

    onVerify().thenAnswer((_) async => User.fromJson(userJson()));
    await vm.submitDetails(_phone, signUp: _signUp);

    expect(stateOf(SignInMode.signup).step, OtpStep.done);
    verify(() => auth.requestOtp(any())).called(1);
  });

  test('changing the details keeps the code; changing the number asks for another', () async {
    stubSend();
    final vm = open(SignInMode.signup);
    await vm.submitDetails(_phone, signUp: _signUp);
    vm.editDetails();
    await vm.submitDetails(_phone, signUp: _signUp);
    expect(stateOf(SignInMode.signup).step, OtpStep.enterCode);
    verify(() => auth.requestOtp(_phone)).called(1);

    vm.editDetails();
    await vm.submitDetails('9822001100', signUp: _signUp);
    expect(stateOf(SignInMode.signup).phone, '9822001100');
    verify(() => auth.requestOtp('9822001100')).called(1);
  });

  test('starting again forgets the number and the sign-up', () async {
    stubSend();
    onVerify().thenThrow(const BusinessRuleFailure(AuthErrorCodes.accountNotFound, 'No account.'));
    final vm = open(SignInMode.login);
    await vm.submitDetails(_phone);
    await vm.verify('123456');

    vm.restart();

    final state = stateOf(SignInMode.login);
    expect(state.phone, isNull);
    expect(state.isSignUp, isFalse);
    expect(state.heldCode, isNull);
    expect(state.step, OtpStep.enterDetails);
  });
}

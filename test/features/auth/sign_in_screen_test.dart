import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/network/session_expiry.dart';
import 'package:customer_florex_app/features/auth/domain/auth_repository.dart';
import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/auth/domain/auth_error_codes.dart';
import 'package:customer_florex_app/features/auth/domain/otp_challenge.dart';
import 'package:customer_florex_app/features/auth/domain/sign_in_mode.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/auth_providers.dart';
import 'package:customer_florex_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:customer_florex_app/features/cart/domain/cart_repository.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_providers.dart';
import 'package:customer_florex_app/features/notifications/domain/push.dart';
import 'package:customer_florex_app/features/notifications/presentation/notification_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';

class MockAuth extends Mock implements AuthRepository {}

class MockCart extends Mock implements CartMerger {}

class MockPushTokens extends Mock implements PushTokenProvider {}

class MockDevices extends Mock implements DeviceRegistrar {}

/// The sign-in screen, the one screen a customer cannot get past if it is
/// wrong. These are widget tests rather than view-model tests because what is
/// being checked is what the customer can actually see and press: that the
/// code step replaces the address step, that the code field is as long as the
/// server said, and that the resend button stays down while the cooldown runs.
void main() {
  late MockAuth auth;
  late MockCart cart;
  late MockPushTokens pushTokens;

  setUpAll(() => registerFallbackValue(SignInMode.login));

  setUp(() {
    auth = MockAuth();
    cart = MockCart();
    pushTokens = MockPushTokens();

    // PostSignInTasks runs on every successful sign-in. Stubbed quietly: a
    // cart merge or a push registration is not what these tests are about,
    // and an unstubbed call would surface as a failed sign-in.
    when(cart.mergeGuestCart).thenAnswer((_) async {});
    when(pushTokens.currentToken).thenAnswer((_) async => null);
  });

  Future<void> pump(WidgetTester tester, {String at = '/sign-in'}) async {
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
        GoRoute(
          path: '/sign-up',
          builder: (_, _) => const SignInScreen(mode: SignInMode.signup),
        ),
        GoRoute(
          path: '/sign-in/help',
          builder: (_, _) => const Scaffold(body: Text('help')),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          cartMergerProvider.overrideWithValue(cart),
          pushTokenProvider.overrideWithValue(pushTokens),
          deviceRegistrarProvider.overrideWithValue(MockDevices()),
          sessionExpiryProvider.overrideWithValue(SessionExpirySignal()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// FlorexField draws its label as rich text so the required asterisk can be red,
  /// which means the label reads 'Email address *' - hence a containing match
  /// rather than an exact one.
  Finder label(String text) => find.textContaining(text, findRichText: true);

  /// The server's answer to a send, with a deliberately non-default length so
  /// a hardcoded six would fail this test.
  void stubSend({int codeLength = 5, int resendIn = 45}) {
    when(() => auth.requestOtp(any())).thenAnswer(
      (_) async => OtpChallenge(
        resendIn: Duration(seconds: resendIn),
        expiresIn: const Duration(minutes: 7),
        codeLength: codeLength,
      ),
    );
  }

  testWidgets('the address step asks for an email and nothing else', (tester) async {
    await pump(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(label('Email address'), findsOneWidget);
    expect(find.text('SEND CODE'), findsOneWidget);
    // No password, and no phone number: neither exists in this flow.
    expect(label('Password'), findsNothing);
    expect(label('Mobile number'), findsNothing);
  });

  testWidgets('a malformed address never reaches the server', (tester) async {
    stubSend();
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).first, 'not-an-address');
    await tester.tap(find.text('SEND CODE'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address, like you@example.com.'), findsOneWidget);
    verifyNever(() => auth.requestOtp(any()));
  });

  testWidgets('sending a code moves to the code step with the servers length', (tester) async {
    stubSend(codeLength: 5, resendIn: 45);
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).first, 'asha@example.com');
    await tester.tap(find.text('SEND CODE'));
    await tester.pumpAndSettle();

    expect(find.text('Check your email'), findsOneWidget);
    // The address is shown, and the figures are the server's, not the app's.
    expect(find.textContaining('asha@example.com'), findsOneWidget);
    expect(find.textContaining('5-digit code'), findsWidgets);
    expect(find.textContaining('7 minutes'), findsOneWidget);
    expect(find.text('VERIFY'), findsOneWidget);

    // The resend button is down for as long as the server said.
    expect(find.text('You can ask for another code in 45s.'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
      reason: 'the resend button must not offer what the server is about to refuse',
    );
    verify(() => auth.requestOtp('asha@example.com')).called(1);
  });

  testWidgets('a code of the wrong length is refused before any call', (tester) async {
    stubSend(codeLength: 6);
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).first, 'asha@example.com');
    await tester.tap(find.text('SEND CODE'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '123');
    await tester.tap(find.text('VERIFY'));
    await tester.pumpAndSettle();

    expect(find.text('The code is 6 digits.'), findsOneWidget);
    verifyNever(
      () => auth.verifyOtp(
        email: any(named: 'email'),
        code: any(named: 'code'),
        mode: any(named: 'mode'),
        name: any(named: 'name'),
      ),
    );
  });

  testWidgets('a verified code signs in and leaves the screen', (tester) async {
    stubSend(codeLength: 6);
    when(
      () => auth.verifyOtp(
        email: any(named: 'email'),
        code: any(named: 'code'),
        mode: any(named: 'mode'),
        name: any(named: 'name'),
      ),
    ).thenAnswer((_) async => User.fromJson(userJson()));

    await pump(tester);
    await tester.enterText(find.byType(TextFormField).first, 'asha@example.com');
    await tester.tap(find.text('SEND CODE'));
    await tester.pumpAndSettle();

    // A login asks for the code only.
    expect(label('Your name'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('VERIFY'));
    await tester.pumpAndSettle();

    // Nothing to pop back to in the test router, so it falls through to home.
    expect(find.text('home'), findsOneWidget);
    verify(() => auth.verifyOtp(email: 'asha@example.com', code: '123456', mode: SignInMode.login)).called(1);
  });

  testWidgets('a login with no account asks for a name and signs up with the same code', (tester) async {
    stubSend(codeLength: 6);
    when(
      () => auth.verifyOtp(
        email: any(named: 'email'),
        code: any(named: 'code'),
        mode: SignInMode.login,
      ),
    ).thenThrow(
      const BusinessRuleFailure(
        AuthErrorCodes.accountNotFound,
        'No account yet.',
        fieldErrors: {
          'name': ['There is no FLOREX account for this email yet. Enter your name to create one.'],
        },
      ),
    );
    when(
      () => auth.verifyOtp(
        email: any(named: 'email'),
        code: any(named: 'code'),
        mode: SignInMode.signup,
        name: any(named: 'name'),
      ),
    ).thenAnswer((_) async => User.fromJson(userJson()));

    await pump(tester);
    await tester.enterText(find.byType(TextFormField).first, 'asha@example.com');
    await tester.tap(find.text('SEND CODE'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('VERIFY'));
    await tester.pumpAndSettle();

    expect(label('Your name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'Asha Kulkarni');
    await tester.ensureVisible(find.text('CREATE ACCOUNT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CREATE ACCOUNT'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    verify(
      () => auth.verifyOtp(email: 'asha@example.com', code: '123456', mode: SignInMode.signup, name: 'Asha Kulkarni'),
    ).called(1);
  });

  testWidgets('sign-up asks for a name first, then only the code', (tester) async {
    stubSend(codeLength: 6);
    when(
      () => auth.verifyOtp(
        email: any(named: 'email'),
        code: any(named: 'code'),
        mode: any(named: 'mode'),
        name: any(named: 'name'),
      ),
    ).thenAnswer((_) async => User.fromJson(userJson()));

    await pump(tester, at: '/sign-up');
    expect(label('Your name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Asha Kulkarni');
    await tester.enterText(find.byType(TextFormField).last, 'asha@example.com');
    await tester.tap(find.text('SEND CODE'));
    await tester.pumpAndSettle();

    expect(label('Your name'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('CREATE ACCOUNT'));
    await tester.pumpAndSettle();

    verify(
      () => auth.verifyOtp(email: 'asha@example.com', code: '123456', mode: SignInMode.signup, name: 'Asha Kulkarni'),
    ).called(1);
  });

  testWidgets('the address can be changed, which forgets the code step', (tester) async {
    stubSend();
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).first, 'wrong@example.com');
    await tester.tap(find.text('SEND CODE'));
    await tester.pumpAndSettle();
    expect(find.text('Check your email'), findsOneWidget);

    await tester.tap(find.text('Use a different email address'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(label('Email address'), findsOneWidget);
  });
}

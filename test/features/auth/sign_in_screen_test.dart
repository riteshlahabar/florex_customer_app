import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/cart/presentation/widgets/cart_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/form_finders.dart';
import '../../support/screen_api.dart';

/// Answers the two sign-in calls as the server does. [refusals] are given in
/// turn to the first verifies; after them the code is right.
class _SignInApi extends ScreenApi {
  _SignInApi({this.codeLength = 6, List<Failure> refusals = const []}) : _refusals = [...refusals];

  final int codeLength;
  final List<Failure> _refusals;
  final sent = <Object?>[];
  final verified = <Map<String, dynamic>>[];

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) async {
    switch (path) {
      case '/auth/otp/send':
        sent.add(body);
        return ok({'resend_in': 45, 'expires_in_minutes': 7, 'code_length': codeLength});
      case '/auth/otp/verify':
        verified.add(body! as Map<String, dynamic>);
        if (_refusals.isNotEmpty) throw _refusals.removeAt(0);
        return ok({'token': 'new-token', 'expires_at_iso': '2099-01-01T00:00:00+05:30', 'user': me});
      default:
        return super.post(path, body: body, query: query);
    }
  }
}

const _noAccount = BusinessRuleFailure('ACCOUNT_NOT_FOUND', 'There is no account.', fieldErrors: {
  'name': ['There is no account.'],
});

/// The sign-in and sign-up screens in the real app: what the customer sees and
/// presses, what is sent, and where they land.
void main() {
  Future<AppHarness> open(WidgetTester tester, _SignInApi api, {String at = Routes.signIn}) =>
      AppHarness.open(tester, at, api: api, signedIn: false);

  Future<void> press(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pump();
    await tester.tap(find.text(label));
    await AppHarness.settle(tester);
  }

  Future<void> sendCode(WidgetTester tester, [String phone = '9876543210']) async {
    await tester.enterText(fieldNamed('Mobile number'), phone);
    await press(tester, 'SEND CODE ON WHATSAPP');
  }

  Future<void> enterCode(WidgetTester tester, {String button = 'VERIFY'}) async {
    await tester.enterText(fieldNamed('One-time code'), '123456');
    await press(tester, button);
  }

  Future<void> fillSignUp(WidgetTester tester, {String email = 'asha@example.com'}) async {
    await tester.enterText(fieldNamed('Full name'), 'Asha Kulkarni');
    await tester.enterText(fieldNamed('Email address'), email);
    await press(tester, 'Individual');
  }

  /// Runs the 45-second countdown out, so no timer is left pending.
  Future<void> waitForResend(WidgetTester tester) async {
    for (var second = 0; second < 46; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('sign-in asks for a mobile number and nothing else', (tester) async {
    await open(tester, _SignInApi());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(fieldNamed('Mobile number'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget, reason: 'no email and no password');
  });

  testWidgets('a wrong number never reaches the server', (tester) async {
    final api = _SignInApi();
    await open(tester, api);

    await sendCode(tester, '12345');

    expect(find.text('Enter a valid 10-digit Indian mobile number.'), findsOneWidget);
    expect(api.sent, isEmpty);
  });

  testWidgets('sending a code shows the server\'s length, lifetime and wait', (tester) async {
    final api = _SignInApi(codeLength: 5);
    await open(tester, api);

    await sendCode(tester);

    expect(api.sent, [
      {'phone': '9876543210'},
    ]);
    expect(find.text('Check your WhatsApp'), findsOneWidget);
    expect(find.textContaining('+91 98765 43210'), findsOneWidget);
    expect(find.textContaining('5-digit code'), findsWidgets);
    expect(find.textContaining('7 minutes'), findsOneWidget);
    expect(find.textContaining('You can ask for another code in 4'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);

    await waitForResend(tester);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNotNull);
  });

  testWidgets('a code of the wrong length is refused before any call', (tester) async {
    final api = _SignInApi();
    await open(tester, api);
    await sendCode(tester);

    await tester.enterText(fieldNamed('One-time code'), '123');
    await press(tester, 'VERIFY');

    expect(find.text('The code is 6 digits.'), findsOneWidget);
    expect(api.verified, isEmpty);
    await waitForResend(tester);
  });

  testWidgets('the server\'s refusal shows under the code', (tester) async {
    await open(
      tester,
      _SignInApi(refusals: const [
        BusinessRuleFailure('OTP_INVALID', 'That code is not right.', fieldErrors: {
          'code': ['That code is not right.'],
        }),
      ]),
    );
    await sendCode(tester);
    await enterCode(tester);

    expect(find.text('That code is not right.'), findsOneWidget);
    await waitForResend(tester);
  });

  testWidgets('a right code signs in and goes Home when there is nowhere to go back to', (tester) async {
    final api = _SignInApi();
    final app = await open(tester, api);
    await sendCode(tester);
    await enterCode(tester);

    expect(api.verified.single, {'phone': '9876543210', 'code': '123456', 'mode': 'login'});
    expect(find.text('You are signed in.'), findsOneWidget);
    expect(app.location, Routes.home);
  });

  testWidgets('a guest signs in from the cart and is back on it', (tester) async {
    final app = await open(tester, _SignInApi(), at: Routes.cart);
    expect(find.byType(CartGate), findsOneWidget);

    await press(tester, 'SIGN IN');
    expect(app.location, Routes.signIn);
    await sendCode(tester);
    await enterCode(tester);

    expect(app.location, Routes.cart);
    expect(find.text('Items in your cart'), findsOneWidget);
  });

  testWidgets('a guest who asked for a page that needs a session gets it after signing in', (tester) async {
    final app = await open(tester, _SignInApi(), at: Routes.profile);
    expect(app.location, Routes.signIn);

    await sendCode(tester);
    await enterCode(tester);

    expect(app.location, Routes.profile);
  });

  testWidgets('sign-up asks for everything the server needs, each with its own message', (tester) async {
    final api = _SignInApi();
    await open(tester, api, at: Routes.signUp);

    await press(tester, 'SEND CODE ON WHATSAPP');
    expect(find.text('Please enter your full name.'), findsOneWidget);
    expect(find.text('Please enter your mobile number.'), findsOneWidget);
    expect(find.text('Please enter your email address.'), findsOneWidget);
    expect(find.text('Choose Individual or Business.'), findsOneWidget);

    await press(tester, 'Business');
    await press(tester, 'SEND CODE ON WHATSAPP');
    expect(find.text('Please enter your business name.'), findsOneWidget);

    await tester.enterText(fieldNamed('GSTIN'), '27ABC');
    await press(tester, 'SEND CODE ON WHATSAPP');
    expect(find.text('Enter a valid 15-character GSTIN, or leave it empty.'), findsOneWidget);
    expect(api.sent, isEmpty);
  });

  testWidgets('a business signs up and is shown that the account waits for approval', (tester) async {
    final api = _SignInApi()..me = closedUserJson('pending');
    final app = await open(tester, api, at: Routes.signUp);

    await tester.enterText(fieldNamed('Full name'), 'Asha Kulkarni');
    await tester.enterText(fieldNamed('Email address'), 'asha@example.com');
    await press(tester, 'Business');
    await tester.enterText(fieldNamed('Business name'), 'Asha Flowers');
    await tester.enterText(fieldNamed('GSTIN'), '27abcde1234f1z5');
    await sendCode(tester);
    await enterCode(tester, button: 'CREATE ACCOUNT');

    expect(api.verified.single, {
      'phone': '9876543210',
      'code': '123456',
      'mode': 'signup',
      'name': 'Asha Kulkarni',
      'email': 'asha@example.com',
      'customer_type': 'business',
      'business_name': 'Asha Flowers',
      'gstin': '27ABCDE1234F1Z5',
    });
    expect(app.location, Routes.approval);
    expect(find.text('Waiting for approval'), findsOneWidget);
  });

  testWidgets('a login with no account asks for the details and signs up with the same code', (tester) async {
    final api = _SignInApi(refusals: const [_noAccount]);
    await open(tester, api);
    await sendCode(tester);
    await enterCode(tester);

    expect(find.textContaining('There is no FLOREX account for this number yet'), findsOneWidget);
    api.me = closedUserJson('pending');
    await fillSignUp(tester);
    await press(tester, 'CREATE ACCOUNT');

    expect(api.sent, hasLength(1), reason: 'the code already typed is used again');
    expect(api.verified.last['mode'], 'signup');
    expect(api.verified.last['code'], '123456');
    expect(find.text('Waiting for approval'), findsOneWidget);
  });

  testWidgets('a login that became a sign-up can go back to signing in', (tester) async {
    await open(tester, _SignInApi(refusals: const [_noAccount]));
    await sendCode(tester);
    await enterCode(tester);
    expect(fieldNamed('Full name'), findsOneWidget);

    await press(tester, 'Already have an account? Sign in');

    expect(find.text('Welcome back'), findsOneWidget);
    expect(fieldNamed('Full name'), findsNothing);
    expect(find.text('SEND CODE ON WHATSAPP'), findsOneWidget);
  });

  testWidgets('an email already in use is shown on its field and corrected without a new code', (tester) async {
    final api = _SignInApi(refusals: const [
      BusinessRuleFailure('EMAIL_IN_USE', 'That email is taken.', fieldErrors: {
        'email': ['That email is taken.'],
      }),
    ]);
    await open(tester, api, at: Routes.signUp);
    await fillSignUp(tester);
    await sendCode(tester);
    await enterCode(tester, button: 'CREATE ACCOUNT');
    expect(find.text('That email is taken.'), findsOneWidget);

    await tester.enterText(fieldNamed('Email address'), 'asha.k@example.com');
    await press(tester, 'CREATE ACCOUNT');

    expect(api.sent, hasLength(1));
    expect(api.verified.last['email'], 'asha.k@example.com');
    expect(find.text('You are signed in.'), findsOneWidget);
  });

  testWidgets('the number can be changed from the code step', (tester) async {
    await open(tester, _SignInApi());
    await sendCode(tester);

    await press(tester, 'Use a different mobile number');

    expect(find.text('Welcome back'), findsOneWidget);
    expect(fieldNamed('Mobile number'), findsOneWidget);
    await waitForResend(tester);
  });
}

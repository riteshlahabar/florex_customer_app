import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/core/network/session_expiry.dart';
import 'package:customer_florex_app/core/types/money.dart';
import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/features/auth/domain/auth_error_codes.dart';
import 'package:customer_florex_app/features/auth/domain/sign_in_mode.dart';
import 'package:customer_florex_app/features/auth/domain/auth_repository.dart';
import 'package:customer_florex_app/features/auth/domain/otp_challenge.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/auth_providers.dart';
import 'package:customer_florex_app/features/auth/presentation/otp_view_model.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/domain/cart_repository.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_providers.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_view_model.dart';
import 'package:customer_florex_app/features/orders/domain/checkout_details.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/order_parts.dart';
import 'package:customer_florex_app/features/orders/domain/order_repository.dart';
import 'package:customer_florex_app/features/orders/domain/payment_method.dart';
import 'package:customer_florex_app/features/orders/presentation/checkout_view_model.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:customer_florex_app/features/orders/presentation/order_view_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/fixtures.dart';

class MockCart extends Mock implements CartRepository {}

class MockCheckout extends Mock implements CheckoutRepository {}

class MockHistory extends Mock implements OrderHistoryRepository {}

class MockAuth extends Mock implements AuthRepository {}

class MockProfile extends Mock implements ProfileRepository {}

const razorpay = PaymentMethod(value: 'razorpay', label: 'Online (Razorpay)');

const details = CheckoutDetails(
  pincode: '411001',
  deliveryDate: '06-12-2026',
  slotId: 1,
  recipientName: 'Asha',
  recipientPhone: '9876543210',
  area: 'Camp',
  fullAddress: '1 MG Road',
);

void main() {
  setUpAll(() {
    registerFallbackValue(details);
    registerFallbackValue(razorpay);
    registerFallbackValue(SignInMode.login);
  });

  test('a refused coupon returns a failure and keeps the cart on screen', () async {
    final cart = MockCart();
    when(() => cart.get(pincode: any(named: 'pincode'))).thenAnswer((_) async => Cart.fromJson(cartJson(itemCount: 2)));
    when(() => cart.applyCoupon(any())).thenThrow(const BusinessRuleFailure('COUPON_INVALID', 'Expired.'));
    final container = ProviderContainer.test(overrides: [cartRepositoryProvider.overrideWithValue(cart)]);

    await container.read(cartViewModelProvider.future);
    final failure = await container.read(cartViewModelProvider.notifier).applyCoupon('OLD');

    expect(failure, isA<BusinessRuleFailure>());
    expect(container.read(cartViewModelProvider).value!.totals.itemCount, 2);
    expect(container.read(cartCountProvider), 2);
  });

  test('PRICE_CHANGED at placement re-quotes and keeps the failure for the customer', () async {
    final checkout = MockCheckout();
    var quotes = 0;
    when(
      () => checkout.quote(any()),
    ).thenAnswer((_) async => OrderQuote.fromJson(quoteJson(++quotes == 1 ? 49900 : 59900, isTestMode: true)));
    when(
      () => checkout.place(
        any(),
        expectedTotalPaise: any(named: 'expectedTotalPaise'),
        paymentMethod: any(named: 'paymentMethod'),
      ),
    ).thenThrow(
      const PriceChangedFailure(
        'Prices changed.',
        expected: Money(paise: 49900, display: '₹499'),
        actual: Money(paise: 59900, display: '₹599'),
      ),
    );
    final container = ProviderContainer.test(overrides: [checkoutRepositoryProvider.overrideWithValue(checkout)]);
    final sub = container.listen(checkoutViewModelProvider, (_, _) {});
    final vm = container.read(checkoutViewModelProvider.notifier);

    await vm.requestQuote(details);
    await vm.placeAndPay();

    final state = sub.read();
    expect(state.step, CheckoutStep.quoted);
    expect(state.quote!.expectedTotalPaise, 59900);
    expect(state.failure, isA<PriceChangedFailure>());
    verify(() => checkout.place(any(), expectedTotalPaise: 49900, paymentMethod: razorpay)).called(1);
  });

  group('session', () {
    late MockAuth auth;
    late MockProfile profile;

    setUp(() {
      auth = MockAuth();
      profile = MockProfile();
    });

    ProviderContainer containerWith(SessionExpirySignal expiry) => ProviderContainer.test(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profile),
        sessionExpiryProvider.overrideWithValue(expiry),
      ],
    );

    test('restores the signed-in customer and drops to guest on expiry', () async {
      when(auth.hasSession).thenAnswer((_) async => true);
      when(auth.refreshIfExpiringSoon).thenAnswer((_) async {});
      when(profile.me).thenAnswer((_) async => User.fromJson(userJson()));
      final expiry = SessionExpirySignal();
      final container = containerWith(expiry);
      container.listen(sessionViewModelProvider, (_, _) {});

      expect((await container.read(sessionViewModelProvider.future))!.email, 'asha@example.com');
      expect(container.read(isSignedInProvider), isTrue);

      expiry.notify();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isSignedInProvider), isFalse);
    });

    test('a guest has no session and the profile is never fetched', () async {
      when(auth.hasSession).thenAnswer((_) async => false);
      final container = containerWith(SessionExpirySignal());

      expect(await container.read(sessionViewModelProvider.future), isNull);
      verifyNever(profile.me);
    });
  });

  group('sign-in', () {
    final auth = MockAuth();

    ProviderContainer containerWith() =>
        ProviderContainer.test(overrides: [authRepositoryProvider.overrideWithValue(auth)]);

    test('the address and the code are checked before any call is made', () async {
      when(() => auth.requestOtp(any())).thenAnswer(
        (_) async =>
            const OtpChallenge(resendIn: Duration(seconds: 60), expiresIn: Duration(minutes: 10), codeLength: 6),
      );

      final container = containerWith();
      final vm = container.read(otpViewModelProvider.notifier);

      await vm.sendCode('not-an-address');
      expect((container.read(otpViewModelProvider).failure as ValidationFailure).firstErrorFor('email'), isNotNull);
      verifyNever(() => auth.requestOtp(any()));

      // The code is only checked once there is an address it belongs to -
      // which is exactly when the screen shows the code field.
      await vm.sendCode('asha@example.com');
      await vm.verify('12');
      expect((container.read(otpViewModelProvider).failure as ValidationFailure).firstErrorFor('code'), isNotNull);
      verifyNever(
        () => auth.verifyOtp(
          email: any(named: 'email'),
          code: any(named: 'code'),
          mode: any(named: 'mode'),
          name: any(named: 'name'),
        ),
      );
      expect(container.read(otpViewModelProvider).step, OtpStep.enterCode);
    });

    test('verifying with no address in hand starts the flow again', () async {
      final container = containerWith();
      final vm = container.read(otpViewModelProvider.notifier);

      // Defensive: the code screen cannot be reached without an address, so
      // this is the state restored into a dead end rather than a user action.
      await vm.verify('123456');

      expect(container.read(otpViewModelProvider).step, OtpStep.enterEmail);
      verifyNever(
        () => auth.verifyOtp(
          email: any(named: 'email'),
          code: any(named: 'code'),
          mode: any(named: 'mode'),
          name: any(named: 'name'),
        ),
      );
    });

    test('a sent code carries the server window into the state', () async {
      when(() => auth.requestOtp(any())).thenAnswer(
        (_) async =>
            const OtpChallenge(resendIn: Duration(seconds: 30), expiresIn: Duration(minutes: 7), codeLength: 5),
      );

      final container = containerWith();
      await container.read(otpViewModelProvider.notifier).sendCode(' Asha@Example.com ');
      final state = container.read(otpViewModelProvider);

      expect(state.step, OtpStep.enterCode);
      expect(state.email, 'Asha@Example.com');
      expect(state.codeLength, 5);
      expect(state.expiresIn, const Duration(minutes: 7));
      // The resend button stays down for as long as the server said.
      expect(state.resendIn, 30);
      expect(state.canResend, isFalse);
    });

    test('the code length is the servers, so a 5-digit code is accepted', () async {
      when(() => auth.requestOtp(any())).thenAnswer(
        (_) async =>
            const OtpChallenge(resendIn: Duration(seconds: 30), expiresIn: Duration(minutes: 10), codeLength: 5),
      );

      final container = containerWith();
      final vm = container.read(otpViewModelProvider.notifier);
      await vm.sendCode('asha@example.com');

      // Six digits is now the wrong length, and five is right.
      await vm.verify('123456');
      expect(container.read(otpViewModelProvider).failure, isA<ValidationFailure>());

      await vm.verify('12345');
      expect(container.read(otpViewModelProvider).fieldError('code'), isNull);
    });

    test('a refused send keeps the resend button down for the servers wait', () async {
      when(
        () => auth.requestOtp(any()),
      ).thenThrow(const RateLimitedFailure('Please wait.', retryAfter: Duration(seconds: 41)));

      final container = containerWith();
      await container.read(otpViewModelProvider.notifier).sendCode('asha@example.com');
      final state = container.read(otpViewModelProvider);

      expect(state.resendIn, 41);
      expect(state.canResend, isFalse);
      // The message survives the cooldown write that follows it.
      expect(state.failure, isA<RateLimitedFailure>());
    });

    test('an expired code asks for a new one instead of another try', () async {
      when(() => auth.requestOtp(any())).thenAnswer(
        (_) async =>
            const OtpChallenge(resendIn: Duration(seconds: 1), expiresIn: Duration(minutes: 10), codeLength: 6),
      );
      when(
        () => auth.verifyOtp(
          email: any(named: 'email'),
          code: any(named: 'code'),
          mode: any(named: 'mode'),
          name: any(named: 'name'),
        ),
      ).thenThrow(const BusinessRuleFailure(AuthErrorCodes.otpExpired, 'That code has expired.'));

      final container = containerWith();
      container.listen(sessionViewModelProvider, (_, _) {});
      final vm = container.read(otpViewModelProvider.notifier);
      await vm.sendCode('asha@example.com');
      await vm.verify('123456');

      expect(container.read(otpViewModelProvider).needsNewCode, isTrue);
    });

    test('starting again forgets the address', () async {
      when(() => auth.requestOtp(any())).thenAnswer(
        (_) async =>
            const OtpChallenge(resendIn: Duration(seconds: 1), expiresIn: Duration(minutes: 10), codeLength: 6),
      );

      final container = containerWith();
      final vm = container.read(otpViewModelProvider.notifier);
      await vm.sendCode('asha@example.com');
      vm.restart();

      expect(container.read(otpViewModelProvider).email, isNull);
      expect(container.read(otpViewModelProvider).step, OtpStep.enterEmail);
    });
  });

  test('a paged list appends the next page and stops at the last one', () async {
    final history = MockHistory();
    when(() => history.list(page: any(named: 'page'))).thenAnswer((call) async {
      final page = call.namedArguments[#page] as int;
      return Paged(
        items: [OrderSummary.fromJson(orderSummaryJson('FX$page'))],
        meta: PageMeta(currentPage: page, lastPage: 2, total: 2),
      );
    });
    final container = ProviderContainer.test(overrides: [orderHistoryRepositoryProvider.overrideWithValue(history)]);
    final sub = container.listen(ordersListViewModelProvider, (_, _) {});

    await container.read(ordersListViewModelProvider.future);
    await container.read(ordersListViewModelProvider.notifier).loadMore();
    await container.read(ordersListViewModelProvider.notifier).loadMore();

    expect(sub.read().value!.items.map((o) => o.orderNumber), ['FX1', 'FX2']);
    expect(sub.read().value!.hasMore, isFalse);
    verify(() => history.list(page: 2)).called(1);
  });
}

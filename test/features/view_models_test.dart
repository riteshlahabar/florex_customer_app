import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/core/network/session_expiry.dart';
import 'package:customer_florex_app/core/types/money.dart';
import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/features/auth/domain/auth_repository.dart';
import 'package:customer_florex_app/features/auth/domain/user.dart';
import 'package:customer_florex_app/features/auth/presentation/auth_providers.dart';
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

class MockMerger extends Mock implements CartMerger {}

class MockCheckout extends Mock implements CheckoutRepository {}

class MockHistory extends Mock implements OrderHistoryRepository {}

class MockAuth extends Mock implements AuthRepository {}

class MockProfile extends Mock implements ProfileRepository {}

class _SignedIn extends SessionViewModel {
  @override
  Future<User?> build() async => User.fromJson(userJson());
}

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
  });

  test('a refused coupon returns a failure and keeps the cart on screen', () async {
    final cart = MockCart();
    when(() => cart.get(pincode: any(named: 'pincode'))).thenAnswer((_) async => Cart.fromJson(cartJson(itemCount: 2)));
    when(() => cart.applyCoupon(any())).thenThrow(const BusinessRuleFailure('COUPON_INVALID', 'Expired.'));
    final container = ProviderContainer.test(
      overrides: [
        sessionViewModelProvider.overrideWith(_SignedIn.new),
        cartMergerProvider.overrideWithValue(MockMerger()),
        cartRepositoryProvider.overrideWithValue(cart),
      ],
    );

    container.listen(cartViewModelProvider, (_, _) {});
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

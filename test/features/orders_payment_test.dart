import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/orders/data/order_repository_impl.dart';
import 'package:customer_florex_app/features/orders/domain/checkout_details.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/order_parts.dart';
import 'package:customer_florex_app/features/orders/domain/order_repository.dart';
import 'package:customer_florex_app/features/orders/domain/payment_gateway.dart';
import 'package:customer_florex_app/features/orders/domain/payment_method.dart';
import 'package:customer_florex_app/features/orders/domain/payment_repository.dart';
import 'package:customer_florex_app/features/orders/domain/payment_request.dart';
import 'package:customer_florex_app/features/orders/presentation/checkout_view_model.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/domain/cart_repository.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/fixtures.dart';
import '../support/screen_api.dart';
import '../support/screen_api_orders.dart';

class MockCheckout extends Mock implements CheckoutRepository {}

class MockGateway extends Mock implements PaymentGateway {}

class MockPayments extends Mock implements PaymentRepository {}

class MockCart extends Mock implements CartRepository {}

const razorpay = PaymentMethod(value: 'razorpay', label: 'Online (Razorpay)');

const details = CheckoutDetails(
  pincode: '422001',
  deliveryDate: '24-12-2026',
  slotId: 1,
  recipientName: 'Asha',
  recipientPhone: '9876543210',
  area: 'College Road',
  fullAddress: '12 Rose Villa',
);

void main() {
  late MockCheckout checkout;
  late MockGateway gateway;
  late MockPayments payments;
  late ProviderContainer container;

  Order orderWith([Map<String, dynamic> changes = const {}]) =>
      Order.fromJson({...unpaidOrder, 'payment': paymentJson, ...changes});
  final order = orderWith();
  const receipt = PaymentReceipt(
    razorpayOrderId: 'order_abc',
    razorpayPaymentId: 'pay_abc',
    razorpaySignature: 'signed',
  );

  setUpAll(() {
    registerFallbackValue(details);
    registerFallbackValue(razorpay);
    registerFallbackValue(receipt);
    registerFallbackValue(PaymentCheckout.maybe(paymentJson));
  });

  setUp(() {
    checkout = MockCheckout();
    gateway = MockGateway();
    payments = MockPayments();
    when(() => gateway.isReady).thenReturn(true);
    when(() => gateway.pay(any())).thenAnswer((_) async => receipt);
    when(() => payments.verify(any())).thenAnswer((_) async => orderWith(paidOrder));
    final cart = MockCart();
    when(() => cart.get(pincode: any(named: 'pincode'))).thenAnswer((_) async => Cart.fromJson(cartJson()));
    container = ProviderContainer.test(overrides: [
      checkoutRepositoryProvider.overrideWithValue(checkout),
      paymentGatewayProvider.overrideWithValue(gateway),
      paymentRepositoryProvider.overrideWithValue(payments),
      cartRepositoryProvider.overrideWithValue(cart),
    ]);
    container.listen(checkoutViewModelProvider, (_, _) {});
  });

  CheckoutState state() => container.read(checkoutViewModelProvider);
  CheckoutViewModel vm() => container.read(checkoutViewModelProvider.notifier);

  /// Answers each quote in turn; the last answer repeats.
  void offer(List<List<Map<String, String>>> answers, {bool isTestMode = false}) {
    var call = 0;
    when(() => checkout.quote(any())).thenAnswer((_) async {
      final methods = answers[call < answers.length ? call : answers.length - 1];
      call++;
      return OrderQuote.fromJson(quoteJson(49900, methods: methods, isTestMode: isTestMode));
    });
  }

  When<Future<Order>> whenPlacing() => when(
        () => checkout.place(
          any(),
          expectedTotalPaise: any(named: 'expectedTotalPaise'),
          paymentMethod: any(named: 'paymentMethod'),
        ),
      );

  void verifyNothingPlaced() => verifyNever(
        () => checkout.place(
          any(),
          expectedTotalPaise: any(named: 'expectedTotalPaise'),
          paymentMethod: any(named: 'paymentMethod'),
        ),
      );

  group('paying online', () {
    test('an order is placed with the online method and goes on to payment', () async {
      offer([
        [razorpayJson],
      ]);
      whenPlacing().thenAnswer((_) async => order);

      await vm().requestQuote(details);
      expect(state().paymentMethod, razorpay);
      await vm().placeAndPay();

      expect(state().step, CheckoutStep.done);
      expect(state().order, same(order));
      verify(() => checkout.place(any(), expectedTotalPaise: 49900, paymentMethod: razorpay)).called(1);
      verify(() => gateway.pay(order.paymentRequest!.checkout!)).called(1);
      verify(() => payments.verify(receipt)).called(1);
    });

    test('in test mode the gateway is skipped, ready or not', () async {
      when(() => gateway.isReady).thenReturn(false);
      offer([
        [razorpayJson],
      ], isTestMode: true);
      whenPlacing().thenAnswer((_) async => orderWith({...paidOrder, 'payment': bypassedPaymentJson}));

      await vm().requestQuote(details);
      await vm().placeAndPay();

      expect(state().step, CheckoutStep.done);
      expect(state().order!.payment.isPaid, isTrue);
      verifyNever(() => gateway.pay(any()));
      verifyNever(() => payments.verify(any()));
    });

    test('an order this app cannot take the payment for is never placed', () async {
      when(() => gateway.isReady).thenReturn(false);
      offer([
        [razorpayJson],
      ]);

      await vm().requestQuote(details);
      expect(state().paymentMethod, isNull);
      await vm().confirmAndPay(details);

      verifyNothingPlaced();
    });

    test('cash on delivery is ignored when a server still lists it', () async {
      offer([
        [codJson, razorpayJson],
        [codJson],
      ]);

      await vm().requestQuote(details);
      expect(state().paymentMethod, razorpay);

      await vm().requestQuote(details);
      expect(state().paymentMethod, isNull);
      await vm().placeAndPay();
      verifyNothingPlaced();
    });

    test('with no method available nothing can be placed', () async {
      offer([[]]);

      await vm().requestQuote(details);
      await vm().placeAndPay();

      expect(state().paymentMethod, isNull);
      verifyNothingPlaced();
    });

    test('online payment refused at placement shows the reason and is no longer offered', () async {
      offer([
        [razorpayJson],
        [],
      ]);
      whenPlacing().thenThrow(
        const BusinessRuleFailure('ONLINE_PAYMENT_UNAVAILABLE', 'Online payment is closed.', fieldErrors: {
          'payment_method': ['Online payment is closed.'],
        }),
      );

      await vm().requestQuote(details);
      await vm().placeAndPay();

      expect(state().step, CheckoutStep.quoted);
      expect(state().failure!.message, 'Online payment is closed.');
      expect(state().paymentMethod, isNull);
      expect(state().order, isNull);
    });
  });

  group('price consent', () {
    void quoteTotals(List<int> totals) {
      var call = 0;
      when(() => checkout.quote(any())).thenAnswer((_) async => OrderQuote.fromJson(quoteJson(totals[call++])));
    }

    test('an unchanged total is placed at once', () async {
      quoteTotals([49900, 49900]);
      whenPlacing().thenAnswer((_) async => order);

      await vm().requestQuote(details);
      await vm().confirmAndPay(details);

      expect(state().order, same(order));
      verify(() => checkout.place(any(), expectedTotalPaise: 49900, paymentMethod: razorpay)).called(1);
    });

    test('a changed total, up or down, is placed only after the customer agrees to it', () async {
      for (final changed in [59900, 39900]) {
        container.invalidate(checkoutViewModelProvider);
        quoteTotals([49900, changed, changed]);
        whenPlacing().thenAnswer((_) async => order);

        await vm().requestQuote(details);
        await vm().confirmAndPay(details);

        verifyNothingPlaced();
        expect(state().step, CheckoutStep.quoted);
        expect(state().quote!.expectedTotalPaise, changed);
        expect(
          state().failure,
          isA<PriceChangedFailure>()
              .having((f) => f.expected.paise, 'expected', 49900)
              .having((f) => f.actual.paise, 'actual', changed),
        );

        await vm().confirmAndPay(details);
        verify(() => checkout.place(any(), expectedTotalPaise: changed, paymentMethod: razorpay)).called(1);
      }
    });
  });

  test('placing sends the payment method', () async {
    final api = ScreenApi();

    final placed = await OrderRepositoryImpl(api).place(details, expectedTotalPaise: 49900, paymentMethod: razorpay);

    expect(api.posted['/orders'], containsPair('payment_method', 'razorpay'));
    expect(placed.payment.isPaid, isFalse);
  });
}

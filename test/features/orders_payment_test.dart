import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/orders/data/order_repository_impl.dart';
import 'package:customer_florex_app/features/orders/domain/checkout_details.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/order_parts.dart';
import 'package:customer_florex_app/features/orders/domain/order_payment.dart';
import 'package:customer_florex_app/features/orders/domain/order_repository.dart';
import 'package:customer_florex_app/features/orders/domain/payment_gateway.dart';
import 'package:customer_florex_app/features/orders/domain/payment_method.dart';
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

class MockCheckout extends Mock implements CheckoutRepository {}

class MockGateway extends Mock implements PaymentGateway {}

class MockCart extends Mock implements CartRepository {}

const cod = PaymentMethod(value: 'cod', label: 'Cash on delivery');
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
  late ProviderContainer container;
  late Order order;

  setUpAll(() async {
    registerFallbackValue(details);
    registerFallbackValue(cod);
    order = (await OrderRepositoryImpl(ScreenApi()).tracking('FX10248')).order;
    registerFallbackValue(order);
  });

  setUp(() {
    checkout = MockCheckout();
    gateway = MockGateway();
    when(() => gateway.isReady).thenReturn(true);
    when(() => gateway.pay(any())).thenAnswer((_) async {});
    final cart = MockCart();
    when(() => cart.get(pincode: any(named: 'pincode'))).thenAnswer((_) async => Cart.fromJson(cartJson()));
    container = ProviderContainer.test(overrides: [
      checkoutRepositoryProvider.overrideWithValue(checkout),
      paymentGatewayProvider.overrideWithValue(gateway),
      cartRepositoryProvider.overrideWithValue(cart),
    ]);
    container.listen(checkoutViewModelProvider, (_, _) {});
  });

  CheckoutState state() => container.read(checkoutViewModelProvider);
  CheckoutViewModel vm() => container.read(checkoutViewModelProvider.notifier);

  /// Answers each quote in turn; the last answer repeats.
  void offer(List<List<Map<String, String>>> answers) {
    var call = 0;
    when(() => checkout.quote(any())).thenAnswer((_) async {
      final methods = answers[call < answers.length ? call : answers.length - 1];
      call++;
      return OrderQuote.fromJson(quoteJson(49900, methods: methods));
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

  group('choosing how to pay', () {
    test('the only method is preselected, and a cash order is placed without a payment step', () async {
      offer([
        [codJson],
      ]);
      whenPlacing().thenAnswer((_) async => order);

      await vm().requestQuote(details);
      expect(state().paymentMethod, cod);
      await vm().placeAndPay();

      expect(state().step, CheckoutStep.done);
      expect(state().order, same(order));
      verify(() => checkout.place(any(), expectedTotalPaise: 49900, paymentMethod: cod)).called(1);
      verifyNever(() => gateway.pay(any()));
    });

    test('with two methods nothing is placed until one is chosen, and online goes on to payment', () async {
      offer([
        [razorpayJson, codJson],
      ]);
      whenPlacing().thenAnswer((_) async => order);

      await vm().requestQuote(details);
      expect(state().paymentMethod, isNull);
      await vm().placeAndPay();
      verifyNothingPlaced();

      vm().choosePaymentMethod(razorpay);
      await vm().requestQuote(details);
      expect(state().paymentMethod, razorpay, reason: 'a new quote keeps the choice');
      await vm().placeAndPay();

      verify(() => checkout.place(any(), expectedTotalPaise: 49900, paymentMethod: razorpay)).called(1);
      verify(() => gateway.pay(order)).called(1);
    });

    test('online is not offered by an app that cannot take the payment', () async {
      when(() => gateway.isReady).thenReturn(false);
      offer([
        [razorpayJson, codJson],
      ]);

      await vm().requestQuote(details);

      expect(state().paymentMethods, [cod]);
      expect(state().paymentMethod, cod);
    });

    test('with no method available nothing can be placed', () async {
      offer([[]]);

      await vm().requestQuote(details);
      await vm().placeAndPay();

      expect(state().paymentMethods, isEmpty);
      verifyNothingPlaced();
    });

    test('a chosen method that has gone is reported, not silently swapped', () async {
      offer([
        [codJson],
        [razorpayJson],
      ]);

      await vm().requestQuote(details);
      await vm().requestQuote(details);

      expect(state().failure!.message, contains('Cash on delivery is no longer available'));
      expect(state().paymentMethod, razorpay);
    });

    test('a method refused at placement shows the reason and what is left', () async {
      offer([
        [codJson],
        [],
      ]);
      whenPlacing().thenThrow(
        const BusinessRuleFailure('COD_UNAVAILABLE', 'Cash on delivery is not available right now.', fieldErrors: {
          'payment_method': ['Cash on delivery is not available right now.'],
        }),
      );

      await vm().requestQuote(details);
      await vm().placeAndPay();

      expect(state().step, CheckoutStep.quoted);
      expect(state().failure!.message, 'Cash on delivery is not available right now.');
      expect(state().paymentMethods, isEmpty);
      expect(state().order, isNull);
    });
  });

  test('placing sends the payment method', () async {
    final api = ScreenApi();

    final placed = await OrderRepositoryImpl(api).place(details, expectedTotalPaise: 49900, paymentMethod: cod);

    expect(api.posted['/orders'], containsPair('payment_method', 'cod'));
    expect(placed.payment.isCod, isTrue);
    expect(placed.payment.isPaid, isFalse);
  });

  group('payment wording', () {
    String words(Map<String, dynamic> json) => OrderPayment.fromJson(json).statusLabel;

    test('the server label is shown as given', () {
      expect(words({'payment_status': 'pending', 'payment_status_label': 'Pay at the door'}), 'Pay at the door');
    });

    test('a missing label falls back to words, never the code', () {
      const expected = {
        'pending': 'Payment pending',
        'paid': 'Paid',
        'failed': 'Payment failed',
        'refund_pending': 'Refund pending',
        'partially_refunded': 'Partially refunded',
        'refunded': 'Refunded',
        'on_hold': 'Contact FLOREX for payment status',
        '': 'Contact FLOREX for payment status',
      };
      for (final MapEntry(key: status, value: text) in expected.entries) {
        expect(words({'payment_status': status, 'payment_status_label': ' '}), text);
      }
      expect(words({'payment_status': 'pending', 'payment_method': 'cod'}), 'Pay cash on delivery');
      expect(OrderPayment.fromJson(const {'payment_method': 'cheque'}).methodLabel, isNull);
    });
  });
}

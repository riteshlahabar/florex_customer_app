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
import '../support/screen_api_orders.dart';

class MockCheckout extends Mock implements CheckoutRepository {}

class MockGateway extends Mock implements PaymentGateway {}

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
  late ProviderContainer container;
  late Order order;

  setUpAll(() async {
    registerFallbackValue(details);
    registerFallbackValue(razorpay);
    order = (await OrderRepositoryImpl(ScreenApi()).tracking('FX10248')).order;
    registerFallbackValue(order);
  });

  setUp(() {
    checkout = MockCheckout();
    gateway = MockGateway();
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
      verify(() => gateway.pay(order)).called(1);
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

    test('an order whose payment cannot be taken stays awaiting payment', () async {
      const unavailable = UnavailablePaymentGateway();
      when(() => gateway.pay(any())).thenAnswer((call) => unavailable.pay(call.positionalArguments.first as Order));
      offer([
        [razorpayJson],
      ]);
      whenPlacing().thenAnswer((_) async => order);

      await vm().requestQuote(details);
      await vm().placeAndPay();

      expect(state().step, CheckoutStep.awaitingPayment);
      expect(state().order, same(order));
      expect(state().failure, isA<ServiceUnavailableFailure>());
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

  test('placing sends the payment method', () async {
    final api = ScreenApi();

    final placed = await OrderRepositoryImpl(api).place(details, expectedTotalPaise: 49900, paymentMethod: razorpay);

    expect(api.posted['/orders'], containsPair('payment_method', 'razorpay'));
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
    });

    test('a missing method label falls back to words, an older cash order included', () {
      String? method(String value) => OrderPayment.fromJson({'payment_method': value}).methodLabel;

      expect(method('razorpay'), 'Online payment');
      expect(method('cod'), 'Cash on delivery');
      expect(method('cheque'), isNull);
    });

    test('the method is a note under the status, unless the status already names it', () {
      expect(OrderPayment.fromJson(paidOrder).methodNote, isNull);
      expect(OrderPayment.fromJson(const {...paidOrder, 'payment_method': 'razorpay'}).methodNote, 'Online payment');
      expect(OrderPayment.fromJson(oldCashOrder).methodNote, isNull);
    });
  });
}

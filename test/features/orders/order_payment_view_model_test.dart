import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/orders/data/payment_repository_impl.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/payment_gateway.dart';
import 'package:customer_florex_app/features/orders/domain/payment_repository.dart';
import 'package:customer_florex_app/features/orders/domain/payment_request.dart';
import 'package:customer_florex_app/features/orders/presentation/order_payment_view_model.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';
import '../../support/screen_api_orders.dart';

class _MockPayments extends Mock implements PaymentRepository {}

class _MockGateway extends Mock implements PaymentGateway {}

class _MockApi extends Mock implements ApiClient {}

const _number = 'FX10248';
const _receipt = PaymentReceipt(
  razorpayOrderId: 'order_abc',
  razorpayPaymentId: 'pay_abc',
  razorpaySignature: 'signed',
);
const _pending = BusinessRuleFailure('PAYMENT_PENDING', 'We are still checking your payment with the bank.');

Order _order([Map<String, dynamic> changes = const {}]) =>
    Order.fromJson({...unpaidOrder, 'payment': paymentJson, ...changes});

/// Paying for one order. `testWidgets` only for its clock: the checks run on
/// timers.
void main() {
  late _MockPayments payments;
  late _MockGateway gateway;
  late ProviderContainer container;

  setUpAll(() {
    registerFallbackValue(_receipt);
    registerFallbackValue(PaymentCheckout.maybe(paymentJson));
  });

  setUp(() {
    payments = _MockPayments();
    gateway = _MockGateway();
    when(() => gateway.isReady).thenReturn(true);
    when(() => gateway.pay(any())).thenAnswer((_) async => _receipt);
    when(() => payments.payNow(_number)).thenAnswer((_) async => _order());
    container = ProviderContainer(overrides: [
      sessionKeyProvider.overrideWithValue(1),
      paymentRepositoryProvider.overrideWithValue(payments),
      paymentGatewayProvider.overrideWithValue(gateway),
    ]);
    addTearDown(container.dispose);
  });

  OrderPaymentState state() => container.read(orderPaymentViewModelProvider(_number));
  OrderPaymentViewModel vm() => container.read(orderPaymentViewModelProvider(_number).notifier);

  group('Pay now', () {
    testWidgets('a verified payment closes it', (tester) async {
      when(() => payments.verify(any())).thenAnswer((_) async => _order(paidOrder));

      await vm().payNow();

      expect(state().phase, PaymentPhase.closed);
      verify(() => payments.verify(_receipt)).called(1);
    });

    testWidgets('an earlier payment the server found is not taken again', (tester) async {
      when(() => payments.payNow(_number))
          .thenAnswer((_) async => _order({...paidOrder, 'payment': bypassedPaymentJson}));

      await vm().payNow();

      expect(state().phase, PaymentPhase.closed);
      verifyNever(() => gateway.pay(any()));
    });

    for (final code in ['ORDER_ALREADY_PAID', 'ORDER_EXPIRED', 'ORDER_CANCELLED', 'ORDER_NOT_PAYABLE']) {
      testWidgets('$code ends it with the server\'s words', (tester) async {
        when(() => payments.payNow(_number)).thenThrow(BusinessRuleFailure(code, 'It is over.'));

        await vm().payNow();

        expect((state().phase, state().message), (PaymentPhase.closed, 'It is over.'));
        verifyNever(() => gateway.pay(any()));
      });
    }

    for (final failure in const [
      BusinessRuleFailure('ONLINE_PAYMENT_UNAVAILABLE', 'No payment method is open.'),
      NetworkFailure(),
    ]) {
      testWidgets('${failure.runtimeType} shows why and can be tried again', (tester) async {
        when(() => payments.payNow(_number)).thenThrow(failure);

        await vm().payNow();

        expect((state().phase, state().message), (PaymentPhase.ready, failure.message));
      });
    }

    testWidgets('a payment the server could not open can be tried again', (tester) async {
      when(() => payments.payNow(_number)).thenAnswer(
        (_) async => _order({
          'payment': {...paymentJson, 'razorpay_order_id': null},
        }),
      );

      await vm().payNow();

      expect(state().phase, PaymentPhase.ready);
      expect(state().message, contains('could not be opened'));
      verifyNever(() => gateway.pay(any()));
    });

    testWidgets('does nothing while there is no gateway', (tester) async {
      when(() => gateway.isReady).thenReturn(false);

      await vm().payNow();

      expect(state().phase, PaymentPhase.unavailable);
      verifyNever(() => payments.payNow(any()));
    });
  });

  group('the window closed without a payment', () {
    for (final (name, outcome, words) in [
      ('cancelled', const PaymentCancelled(), 'closed before'),
      ('failed', const PaymentFailed('Your bank declined it.'), 'Your bank declined it.'),
    ]) {
      testWidgets('$name: Pay now is back once the server agrees', (tester) async {
        when(() => gateway.pay(any())).thenAnswer((_) async => outcome);
        when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => true);

        await vm().payNow();

        expect(state().phase, PaymentPhase.ready);
        expect(state().message, contains(words));
        verify(() => payments.isAwaitingPayment(_number)).called(1);
      });

      testWidgets('$name, but the server has the payment: it is paid', (tester) async {
        when(() => gateway.pay(any())).thenAnswer((_) async => outcome);
        when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => false);

        await vm().payNow();

        expect((state().phase, state().message), (PaymentPhase.closed, null));
      });
    }

    testWidgets('a gateway that breaks is not taken for a failed payment', (tester) async {
      when(() => gateway.pay(any())).thenThrow(StateError('plugin'));
      when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => false);

      await vm().payNow();

      expect(state().phase, PaymentPhase.closed);
    });
  });

  group('after paying', () {
    testWidgets('PAYMENT_PENDING asks for the status until the server settles it, never to pay again', (tester) async {
      var isAwaiting = true;
      when(() => payments.verify(any())).thenThrow(_pending);
      when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => isAwaiting);

      await vm().payNow();
      expect((state().phase, state().message), (PaymentPhase.checking, _pending.message));

      await tester.pump(OrderPaymentViewModel.checkDelays[0]);
      expect((state().phase, state().message), (PaymentPhase.checking, _pending.message));
      await vm().payNow();
      verify(() => payments.payNow(_number)).called(1);

      isAwaiting = false;
      await tester.pump(OrderPaymentViewModel.checkDelays[1]);
      expect(state().phase, PaymentPhase.closed);
      verify(() => payments.verify(any())).called(1);
      verify(() => payments.isAwaitingPayment(_number)).called(2);
    });

    testWidgets('a lost connection keeps the receipt and hands it over again', (tester) async {
      var isOnline = false;
      when(() => payments.verify(any())).thenAnswer((_) async {
        if (!isOnline) throw const NetworkFailure();
        return _order(paidOrder);
      });

      await vm().payNow();
      expect(state().phase, PaymentPhase.checking);

      isOnline = true;
      await tester.pump(OrderPaymentViewModel.checkDelays[0]);
      expect(state().phase, PaymentPhase.closed);
      verify(() => payments.verify(_receipt)).called(2);
    });

    testWidgets('a payment the server refuses shows its words', (tester) async {
      when(() => payments.verify(any()))
          .thenThrow(const BusinessRuleFailure('PAYMENT_VERIFICATION_FAILED', 'We could not verify this payment.'));

      await vm().payNow();

      expect((state().phase, state().message), (PaymentPhase.ready, 'We could not verify this payment.'));
    });

    testWidgets('the automatic checks end; the customer can still check', (tester) async {
      when(() => payments.verify(any())).thenThrow(_pending);
      when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => true);

      await vm().payNow();
      for (final delay in OrderPaymentViewModel.checkDelays) {
        await tester.pump(delay);
      }
      await tester.pump(const Duration(hours: 1));
      expect(state().phase, PaymentPhase.checking);
      verify(() => payments.isAwaitingPayment(_number)).called(OrderPaymentViewModel.checkDelays.length);

      when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => false);
      await vm().check();
      expect(state().phase, PaymentPhase.closed);
    });
  });

  group('PaymentRepositoryImpl', () {
    late _MockApi api;
    setUp(() => api = _MockApi());

    test('pay now and verify send only what the server asks for', () async {
      when(() => api.post(any(), body: any(named: 'body')))
          .thenAnswer((_) async => ApiResponse(data: {...unpaidOrder, 'payment': paymentJson}));
      final repository = PaymentRepositoryImpl(api);

      expect((await repository.payNow('fx10248')).paymentRequest!.isRequired, isTrue);
      expect((await repository.verify(_receipt)).isAwaitingPayment, isTrue);

      verify(() => api.post('/orders/FX10248/pay')).called(1);
      verify(
        () => api.post('/payments/verify', body: {
          'razorpay_order_id': 'order_abc',
          'razorpay_payment_id': 'pay_abc',
          'razorpay_signature': 'signed',
        }),
      ).called(1);
    });

    test('the status is read strictly, and an odd order number never reaches a URL', () async {
      final repository = PaymentRepositoryImpl(api);
      when(() => api.get('/payments/FX10248')).thenAnswer((_) async => ok(const {'is_awaiting_payment': false}));
      expect(await repository.isAwaitingPayment('FX10248'), isFalse);

      when(() => api.get('/payments/FX10248')).thenAnswer((_) async => ok(const {'status': 'confirmed'}));
      await expectLater(repository.isAwaitingPayment('FX10248'), throwsFormatException);
      await expectLater(repository.isAwaitingPayment('../me'), throwsA(isA<NotFoundFailure>()));
    });
  });
}

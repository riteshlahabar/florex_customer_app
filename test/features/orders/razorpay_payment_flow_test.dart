import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/payment_gateway.dart';
import 'package:customer_florex_app/features/orders/domain/payment_repository.dart';
import 'package:customer_florex_app/features/orders/presentation/order_payment_view_model.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';
import '../../support/razorpay_channel.dart';
import '../../support/screen_api_orders.dart';

class _MockPayments extends Mock implements PaymentRepository {}

const _number = 'FX10248';

Order _order([Map<String, dynamic> changes = const {}]) =>
    Order.fromJson({...unpaidOrder, 'payment': paymentJson, ...changes});

/// Pay now through the bound Razorpay gateway: whatever the window says, the
/// server's answer is the one that counts. `testWidgets` only for its clock.
void main() {
  late RazorpayChannel window;
  late _MockPayments payments;
  late ProviderContainer container;

  setUpAll(() => registerFallbackValue(
        const PaymentReceipt(razorpayOrderId: '', razorpayPaymentId: '', razorpaySignature: ''),
      ));

  setUp(() {
    window = RazorpayChannel();
    addTearDown(RazorpayChannel.remove);
    payments = _MockPayments();
    when(() => payments.payNow(_number)).thenAnswer((_) async => _order());
    when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => true);
    container = ProviderContainer(overrides: [
      sessionKeyProvider.overrideWithValue(1),
      paymentRepositoryProvider.overrideWithValue(payments),
    ]);
    addTearDown(container.dispose);
  });

  OrderPaymentState state() => container.read(orderPaymentViewModelProvider(_number));
  OrderPaymentViewModel vm() => container.read(orderPaymentViewModelProvider(_number).notifier);

  testWidgets('success is paid once the server verified it', (tester) async {
    when(() => payments.verify(any())).thenAnswer((_) async => _order(paidOrder));

    await vm().payNow();

    expect(state().phase, PaymentPhase.closed);
    final sent = verify(() => payments.verify(captureAny())).captured.single as PaymentReceipt;
    expect(
      (sent.razorpayOrderId, sent.razorpayPaymentId, sent.razorpaySignature),
      ('order_abc', 'pay_abc', 'signed'),
    );
  });

  testWidgets('success the server refuses is not paid', (tester) async {
    when(() => payments.verify(any()))
        .thenThrow(const BusinessRuleFailure('PAYMENT_VERIFICATION_FAILED', 'We could not verify this payment.'));

    await vm().payNow();

    expect((state().phase, state().message), (PaymentPhase.ready, 'We could not verify this payment.'));
  });

  testWidgets('success with a value missing is checked, not offered again', (tester) async {
    window.onOpen = () => RazorpayChannel.paid(signature: null);
    when(() => payments.verify(any())).thenThrow(const ValidationFailure('Not valid.'));

    await vm().payNow();
    expect(state().phase, PaymentPhase.checking);

    when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => false);
    await tester.pump(OrderPaymentViewModel.checkDelays[0]);
    expect(state().phase, PaymentPhase.closed);
  });

  for (final (name, answer, words) in [
    ('failure', RazorpayChannel.failed(100, 'Your bank declined it.'), 'Your bank declined it.'),
    ('closing the window', RazorpayChannel.failed(2), 'window was closed'),
    ('an external wallet', RazorpayChannel.wallet('paytm'), 'another way to pay'),
    ('a lost connection', RazorpayChannel.failed(0), 'connection was lost'),
  ]) {
    testWidgets('$name: unpaid says the server, so Pay now is back', (tester) async {
      window.onOpen = () => answer;

      await vm().payNow();

      expect(state().phase, PaymentPhase.ready);
      expect(state().message, contains(words));
      verifyNever(() => payments.verify(any()));
    });

    testWidgets('$name: paid says the server, so it is paid', (tester) async {
      window.onOpen = () => answer;
      when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => false);

      await vm().payNow();

      expect((state().phase, state().message), (PaymentPhase.closed, null));
    });
  }

  testWidgets('offline after paying: no Pay now until the server has answered', (tester) async {
    when(() => payments.verify(any())).thenThrow(const NetworkFailure());

    await vm().payNow();
    expect(state().phase, PaymentPhase.checking);
    await vm().payNow();
    expect(window.opened, hasLength(1));

    when(() => payments.verify(any())).thenAnswer((_) async => _order(paidOrder));
    await tester.pump(OrderPaymentViewModel.checkDelays[0]);
    expect(state().phase, PaymentPhase.closed);
  });

  testWidgets('offline with the window lost: Pay now waits for the server, then finds the payment', (tester) async {
    window.onOpen = () => RazorpayChannel.failed(0);
    when(() => payments.isAwaitingPayment(_number)).thenThrow(const NetworkFailure());

    await vm().payNow();
    expect(state().phase, PaymentPhase.checking);

    when(() => payments.isAwaitingPayment(_number)).thenAnswer((_) async => true);
    await tester.pump(OrderPaymentViewModel.checkDelays[0]);
    expect(state().phase, PaymentPhase.ready);

    when(() => payments.payNow(_number))
        .thenAnswer((_) async => _order({...paidOrder, 'payment': {...paymentJson, 'required': false}}));
    await vm().payNow();
    expect(state().phase, PaymentPhase.closed);
    expect(window.opened, hasLength(1));
  });

  testWidgets('the time ran out in the window: the server ends it', (tester) async {
    window.onOpen = () => RazorpayChannel.failed(2);
    await vm().payNow();
    expect(state().phase, PaymentPhase.ready);

    when(() => payments.payNow(_number))
        .thenThrow(const BusinessRuleFailure('ORDER_EXPIRED', 'The time to pay for this order is over.'));
    await vm().payNow();

    expect((state().phase, state().message), (PaymentPhase.closed, 'The time to pay for this order is over.'));
    expect(window.opened, hasLength(1));
  });

  testWidgets('bypass: the window never opens', (tester) async {
    await vm().start(_order({...paidOrder, 'payment': bypassedPaymentJson}).paymentRequest);

    expect(state().phase, PaymentPhase.closed);
    expect(window.opened, isEmpty);
  });
}

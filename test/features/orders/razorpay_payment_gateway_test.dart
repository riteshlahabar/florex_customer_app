import 'dart:async';

import 'package:customer_florex_app/features/orders/data/razorpay_payment_gateway.dart';
import 'package:customer_florex_app/features/orders/domain/payment_gateway.dart';
import 'package:customer_florex_app/features/orders/domain/payment_request.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';
import '../../support/razorpay_channel.dart';

PaymentCheckout _checkout({DateTime? expiresAt}) =>
    PaymentCheckout.maybe({...paymentJson, 'expires_at': expiresAt?.toIso8601String()})!;

/// The real plugin over a fake native window.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RazorpayChannel window;
  late RazorpayPaymentGateway gateway;

  setUp(() {
    window = RazorpayChannel();
    gateway = RazorpayPaymentGateway();
    addTearDown(RazorpayChannel.remove);
  });

  test('opens with exactly what the server sent, in paise', () async {
    await gateway.pay(_checkout());

    expect(window.opened.single, {
      'key': 'rzp_test_abc',
      'order_id': 'order_abc',
      'amount': 298900,
      'currency': 'INR',
      'name': 'FLOREX',
      'description': 'Order FX10248',
      'prefill': {'name': 'Asha', 'email': 'asha@example.com', 'contact': '+919822001100'},
    });
  });

  test('the window is limited to the time left to pay', () async {
    await gateway.pay(_checkout(expiresAt: DateTime.now().add(const Duration(minutes: 10))));
    expect(window.opened.single['timeout'], inInclusiveRange(590, 600));

    // A phone whose clock is ahead still opens it: the server decides.
    await gateway.pay(_checkout(expiresAt: DateTime.now().subtract(const Duration(minutes: 1))));
    expect(window.opened.last, isNot(contains('timeout')));
  });

  test('success hands back the three values, untouched', () async {
    final outcome = await gateway.pay(_checkout()) as PaymentReceipt;

    expect(
      (outcome.razorpayOrderId, outcome.razorpayPaymentId, outcome.razorpaySignature),
      ('order_abc', 'pay_abc', 'signed'),
    );
  });

  test('success without a signature is still a receipt, for the server to judge', () async {
    window.onOpen = () => RazorpayChannel.paid(signature: null);

    expect((await gateway.pay(_checkout()) as PaymentReceipt).razorpaySignature, isEmpty);
  });

  test('closing the window is a cancel', () async {
    window.onOpen = () => RazorpayChannel.failed(2, 'undefined');

    expect(await gateway.pay(_checkout()), isA<PaymentCancelled>());
  });

  for (final (name, answer, words) in [
    ('a declined payment gives the reason', RazorpayChannel.failed(100, 'Your bank declined it.'), 'Your bank declined it.'),
    ('raw data is not shown', RazorpayChannel.failed(100, '{"error":{}}'), null),
    ('a placeholder is not shown', RazorpayChannel.failed(100, 'undefined'), null),
    ('a fault in the options is not explained', RazorpayChannel.failed(1, 'key is invalid'), null),
  ]) {
    test('failure: $name', () async {
      window.onOpen = () => answer;

      expect((await gateway.pay(_checkout()) as PaymentFailed).message, words);
    });
  }

  test('a lost connection warns against paying twice', () async {
    window.onOpen = () => RazorpayChannel.failed(0, 'Network error');

    expect((await gateway.pay(_checkout()) as PaymentFailed).message, contains('connection was lost'));
  });

  test('an external wallet is not a payment', () async {
    window.onOpen = () => RazorpayChannel.wallet('paytm');

    expect((await gateway.pay(_checkout()) as PaymentFailed).message, contains('another way to pay'));
  });

  test('a plugin that breaks ends the payment instead of hanging', () async {
    window.onOpen = () => throw StateError('plugin');
    expect(await gateway.pay(_checkout()), isA<PaymentFailed>());

    RazorpayChannel.remove();
    expect(await RazorpayPaymentGateway().pay(_checkout()), isA<PaymentFailed>());
  });

  test('an answer kept from before is not taken for the payment open now', () async {
    window.kept = RazorpayChannel.failed(2);
    final native = Completer<Object?>();
    window.onOpen = () => native.future;
    gateway = RazorpayPaymentGateway();
    await pumpEventQueue();

    PaymentOutcome? outcome;
    unawaited(gateway.pay(_checkout()).then((value) => outcome = value));
    await pumpEventQueue();
    expect(outcome, isNull);

    native.complete(RazorpayChannel.paid());
    await pumpEventQueue();
    expect(outcome, isA<PaymentReceipt>());
  });

  test('one gateway pays again and again, each answer once', () async {
    window.onOpen = () => RazorpayChannel.failed(2);
    expect(await gateway.pay(_checkout()), isA<PaymentCancelled>());

    window.onOpen = RazorpayChannel.paid;
    expect(await gateway.pay(_checkout()), isA<PaymentReceipt>());
  });

  test('a disposed gateway hears nothing more', () async {
    final native = Completer<Object?>();
    window.onOpen = () => native.future;
    PaymentOutcome? outcome;
    unawaited(gateway.pay(_checkout()).then((value) => outcome = value));

    gateway.dispose();
    native.complete(RazorpayChannel.paid());
    await pumpEventQueue();

    expect(outcome, isNull);
  });

  test('bound on Android and iOS only', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final (platform, isReady) in [
      (TargetPlatform.android, true),
      (TargetPlatform.iOS, true),
      (TargetPlatform.windows, false),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      final container = ProviderContainer.test();
      expect(container.read(paymentGatewayProvider).isReady, isReady, reason: platform.name);
    }
  });
}

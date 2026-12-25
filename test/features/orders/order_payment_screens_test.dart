import 'package:customer_florex_app/core/presentation/widgets/florex_buttons.dart';
import 'package:customer_florex_app/features/addresses/domain/address.dart';
import 'package:customer_florex_app/features/delivery/domain/delivery_models.dart';
import 'package:customer_florex_app/features/orders/domain/payment_gateway.dart';
import 'package:customer_florex_app/features/orders/domain/payment_request.dart';
import 'package:customer_florex_app/features/orders/presentation/checkout_draft.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';
import '../../support/screen_api_orders.dart';

/// A gateway that is ready and closes the way a test says.
class _Gateway implements PaymentGateway {
  _Gateway(this.outcome);

  PaymentOutcome outcome;
  int opened = 0;

  @override
  bool get isReady => true;

  @override
  Future<PaymentOutcome> pay(PaymentCheckout checkout) async {
    opened++;
    return outcome;
  }
}

const _receipt = PaymentReceipt(
  razorpayOrderId: 'order_abc',
  razorpayPaymentId: 'pay_abc',
  razorpaySignature: 'signed',
);

/// Paying through the real screens: checkout, order placed, order details.
void main() {
  Future<AppHarness> open(WidgetTester tester, String location, ScreenApi api, {PaymentGateway? gateway}) =>
      AppHarness.open(tester, location, api: api, overrides: [
        paymentGatewayProvider.overrideWithValue(gateway ?? const UnavailablePaymentGateway()),
        checkoutDraftProvider.overrideWith(_ReadyDraft.new),
      ]);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await AppHarness.settle(tester);
  }

  final happyWords = find.textContaining(RegExp('with love|LITTLE JOY'));
  final payNow = find.textContaining('PAY NOW');
  final unavailable = find.textContaining('Online payment is not available right now');

  testWidgets('test mode: said at checkout, then the order is shown paid with no gateway', (tester) async {
    final api = ScreenApi(isTestMode: true, payment: bypassedPaymentJson, order: paidOrder);
    final app = await open(tester, '/checkout/payment', api);

    expect(find.textContaining('no money will be taken'), findsOneWidget);
    expect(find.textContaining('& PAY'), findsNothing);
    await tap(tester, find.text('PLACE ORDER'));

    expect(app.location, '/order-placed/FX10248');
    expect(happyWords, findsNWidgets(2));
    expect(find.text('Paid'), findsOneWidget);
    expect(find.textContaining('Payment verification'), findsNothing);
    expect(payNow, findsNothing);
  });

  testWidgets('no test mode and no gateway: the order button is off and says why', (tester) async {
    final api = ScreenApi();
    await open(tester, '/checkout/payment', api);

    expect(find.textContaining('Test mode'), findsNothing);
    expect(unavailable, findsOneWidget);
    expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed, isNull);
    expect(api.posted, isNot(contains('/orders')));
  });

  testWidgets('a paid order goes through the gateway and the server', (tester) async {
    final gateway = _Gateway(_receipt);
    final api = ScreenApi()..afterVerify = paidOrder;
    final app = await open(tester, '/checkout/payment', api, gateway: gateway);

    await tap(tester, find.textContaining('PLACE ORDER & PAY'));

    expect(gateway.opened, 1);
    expect(api.posted['/payments/verify'], containsPair('razorpay_payment_id', 'pay_abc'));
    expect(app.location, '/order-placed/FX10248');
    expect(happyWords, findsNWidgets(2));
    expect(payNow, findsNothing);
  });

  testWidgets('a cancelled payment leaves an honest screen, and Pay now finishes it', (tester) async {
    final gateway = _Gateway(const PaymentCancelled());
    final api = ScreenApi()..afterVerify = paidOrder;
    await open(tester, '/checkout/payment', api, gateway: gateway);

    await tap(tester, find.textContaining('PLACE ORDER & PAY'));
    expect(happyWords, findsNothing);
    expect(find.textContaining('not paid yet'), findsOneWidget);
    expect(find.textContaining('window was closed'), findsOneWidget);

    gateway.outcome = _receipt;
    await tap(tester, payNow);
    expect(api.posted, contains('/orders/FX10248/pay'));
    expect(happyWords, findsNWidgets(2));
    expect(payNow, findsNothing);
  });

  testWidgets('a changed total waits for the customer to agree', (tester) async {
    final api = ScreenApi(isTestMode: true, payment: bypassedPaymentJson, order: paidOrder)
      ..quoteTotals = [298900, 310000];
    await open(tester, '/checkout/payment', api);

    await tap(tester, find.text('PLACE ORDER'));
    expect(api.posted, isNot(contains('/orders')));
    expect(find.textContaining('changed from ₹2989 to ₹3100'), findsOneWidget);
    expect(find.text('₹3100'), findsOneWidget);

    await tap(tester, find.text('PLACE ORDER'));
    expect(api.posted['/orders'], containsPair('expected_total_paise', 310000));
  });

  for (final location in ['/order-placed/FX10248', '/orders/FX10248']) {
    group(location, () {
      testWidgets('an unpaid order offers Pay now', (tester) async {
        final api = ScreenApi()..afterVerify = paidOrder;
        await open(tester, location, api, gateway: _Gateway(_receipt));

        expect(happyWords, findsNothing);
        await tap(tester, payNow);
        expect(find.text('Paid'), findsOneWidget);
        expect(payNow, findsNothing);
      });

      testWidgets('with no gateway it says so instead of offering a button', (tester) async {
        await open(tester, location, ScreenApi());

        expect(payNow, findsNothing);
        expect(unavailable, findsOneWidget);
        expect(happyWords, findsNothing);
      });

      for (final status in ['expired', 'cancelled', 'confirmed']) {
        testWidgets('a $status order has nothing to pay', (tester) async {
          final isPaid = status == 'confirmed';
          final api = ScreenApi(order: {
            ...paidOrder,
            'status': status,
            'status_label': 'Order $status',
            if (!isPaid) ...{'payment_status': 'pending', 'payment_status_label': 'No payment taken'},
          });
          await open(tester, location, api, gateway: _Gateway(_receipt));

          expect(payNow, findsNothing);
          expect(unavailable, findsNothing);
          if (!isPaid) expect(happyWords, findsNothing);
        });
      }
    });
  }
}

/// A checkout with its address and slot already chosen.
class _ReadyDraft extends CheckoutDraftNotifier {
  @override
  CheckoutDraft build() => CheckoutDraft(
        address: Address.fromJson(ScreenApi.address),
        date: const DeliveryDate(display: '24-12-2026', iso: '2026-12-24'),
        slot: const DeliverySlot(id: 4, label: 'Morning', date: '24-12-2026', remaining: 4, isAvailable: true),
      );
}

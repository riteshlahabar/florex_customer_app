import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_buttons.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/addresses/domain/address.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_router.dart';
import 'package:customer_florex_app/features/delivery/domain/delivery_models.dart';
import 'package:customer_florex_app/features/orders/presentation/checkout_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';
import '../../support/razorpay_channel.dart';
import '../../support/screen_api.dart';
import '../../support/screen_api_orders.dart';

/// An order through the real screens: checkout, the order
/// placed page, the order list and details, and cancelling it.
void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> open(WidgetTester tester, String location, ScreenApi api) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 2400);
    addTearDown(tester.view.reset);

    final store = InMemorySecureStore();
    await SecureSessionStore(store).save(
      StoredSession(token: 'test-token', expiresAt: DateTime.now().add(const Duration(days: 30))),
    );
    final container = ProviderContainer(
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(api),
      ],
    );
    addTearDown(container.dispose);
    container.read(checkoutDraftProvider.notifier)
      ..setAddress(Address.fromJson(ScreenApi.address))
      ..setSchedule(
        date: const DeliveryDate(display: '24-12-2026', iso: '2026-12-24'),
        slot: const DeliverySlot(id: 4, label: 'Morning', date: '24-12-2026', remaining: 4, isAvailable: true),
      );
    final router = container.read(appRouterProvider)..go(location);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await settle(tester);
  }

  /// No unpaid order may claim a payment, or show a code instead of words.
  void expectHonestWording() {
    for (final wrong in ['Paid', 'pending', 'razorpay', 'awaiting_confirmation']) {
      expect(find.text(wrong), findsNothing);
    }
    expect(find.textContaining('CONFIRMED'), findsNothing);
  }

  testWidgets('an order the server left unpaid is shown as waiting for payment', (tester) async {
    final window = RazorpayChannel()..onOpen = () => RazorpayChannel.failed(2);
    addTearDown(RazorpayChannel.remove);
    final api = ScreenApi(isTestMode: true);
    await open(tester, '/checkout/payment', api);

    await tester.tap(find.text('PLACE ORDER'));
    await settle(tester);

    expect(api.posted['/orders'], containsPair('payment_method', 'razorpay'));
    expect(window.opened, hasLength(1));
    expect(find.textContaining('with love'), findsNothing);
    expect(find.textContaining('Your order is saved but not paid yet'), findsOneWidget);
    expect(find.text('AWAITING PAYMENT'), findsOneWidget);
    expect(find.text('Payment pending'), findsOneWidget);
    expect(find.textContaining('Payment verification'), findsOneWidget);
    expectHonestWording();
  });

  testWidgets('with only cash on offer it is not shown and the order button is off', (tester) async {
    final api = ScreenApi(paymentMethods: const [codJson]);
    await open(tester, '/checkout/payment', api);

    expect(find.textContaining('Online payment is not available right now'), findsOneWidget);
    expect(find.textContaining('Cash'), findsNothing);
    expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed, isNull);
    await tester.tap(find.textContaining('PLACE ORDER'));
    await settle(tester);
    expect(api.posted, isNot(contains('/orders')));
  });

  testWidgets('the order list and details read correctly', (tester) async {
    await open(tester, '/orders', ScreenApi());
    expect(find.text('Payment pending'), findsOneWidget);
    expectHonestWording();

    await tester.tap(find.text('VIEW ORDER DETAILS'));
    await settle(tester);
    expect(find.text('Online (Razorpay)'), findsOneWidget);
    expect(find.text('Payment pending'), findsOneWidget);
    expectHonestWording();
  });

  testWidgets('an older cash order still opens and reads in words', (tester) async {
    await open(tester, '/orders', ScreenApi(order: oldCashOrder));
    await tester.tap(find.text('VIEW ORDER DETAILS'));
    await settle(tester);
    expect(find.text('Cash on delivery'), findsOneWidget);
    expect(find.text('Pay cash on delivery'), findsOneWidget);
  });

  /// Opens an order, taps [button], confirms with [confirm].
  Future<void> cancel(WidgetTester tester, ScreenApi api, {required String button, required String confirm}) async {
    await open(tester, '/orders/FX10248', api);
    await tester.tap(find.text(button));
    await settle(tester);
    await tester.tap(find.text(confirm));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.posted, contains('/orders/FX10248/cancel'));
  }

  testWidgets('before processing starts the order is cancelled', (tester) async {
    final api = ScreenApi(order: paidOrder)..afterCancel = {'status': 'cancelled', 'is_cancellable': false};
    await cancel(tester, api, button: 'CANCEL THIS ORDER', confirm: 'Cancel order');

    expect(find.text('Order FX10248 cancelled.'), findsOneWidget);
    expect(find.text('CANCEL THIS ORDER'), findsNothing);
    await settle(tester);
  });

  testWidgets('once processing starts the customer sends a request', (tester) async {
    final api = ScreenApi(order: {
      ...paidOrder,
      'status': 'processing',
      'is_cancellable': false,
      'can_request_cancellation': true,
    })
      ..afterCancel = {'can_request_cancellation': false, 'cancellation_requested_on': '13-12-2026 10:30'};
    await cancel(tester, api, button: 'REQUEST CANCELLATION', confirm: 'Send request');

    expect(find.text('Cancellation request for order FX10248 sent to FLOREX.'), findsOneWidget);
    expect(find.textContaining('FLOREX is reviewing your request'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('a cancellation the server turned into a request is never called cancelled', (tester) async {
    final api = ScreenApi(order: paidOrder)
      ..afterCancel = {
        'status': 'processing',
        'is_cancellable': false,
        'cancellation_requested_on': '13-12-2026 10:30',
      };
    await cancel(tester, api, button: 'CANCEL THIS ORDER', confirm: 'Cancel order');

    expect(find.text('Order FX10248 cancelled.'), findsNothing);
    expect(find.text('Cancellation request for order FX10248 sent to FLOREX.'), findsOneWidget);
    await settle(tester);
  });
}

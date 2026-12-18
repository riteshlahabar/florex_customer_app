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

import '../../support/screen_api.dart';

/// A cash on delivery order through the real screens: checkout, the order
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

  /// No cash order may claim a payment, or show a code instead of words.
  void expectHonestWording() {
    for (final wrong in ['Paid', 'pending', 'cod', 'awaiting_confirmation', 'Awaiting payment', 'Online prepaid']) {
      expect(find.text(wrong), findsNothing);
    }
    expect(find.textContaining('Payment verification'), findsNothing);
  }

  testWidgets('from checkout to the order placed page', (tester) async {
    final api = ScreenApi();
    await open(tester, '/checkout/payment', api);

    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    await tester.tap(find.textContaining('PLACE ORDER · '));
    await settle(tester);

    expect(api.posted['/orders'], containsPair('payment_method', 'cod'));
    expect(find.text('Order placed\nwith love!'), findsOneWidget);
    expect(find.text('ORDER RECEIVED - AWAITING FLOREX CONFIRMATION'), findsOneWidget);
    expect(find.text('Pay cash on delivery'), findsOneWidget);
    expect(find.textContaining('pay in cash when it arrives'), findsOneWidget);
    expectHonestWording();
  });

  testWidgets('with no payment method the order button is off', (tester) async {
    final api = ScreenApi(paymentMethods: const []);
    await open(tester, '/checkout/payment', api);

    expect(find.textContaining('No payment method is available'), findsOneWidget);
    expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed, isNull);
    await tester.tap(find.textContaining('PLACE ORDER'));
    await settle(tester);
    expect(api.posted, isNot(contains('/orders')));
  });

  testWidgets('the order list and details read correctly', (tester) async {
    await open(tester, '/orders', ScreenApi());
    expect(find.text('Pay cash on delivery'), findsOneWidget);
    expectHonestWording();

    await tester.tap(find.text('VIEW ORDER DETAILS'));
    await settle(tester);
    expect(find.text('Cash on delivery'), findsOneWidget);
    expect(find.text('Pay cash on delivery'), findsOneWidget);
    expectHonestWording();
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
    final api = ScreenApi()..afterCancel = {'status': 'cancelled', 'is_cancellable': false};
    await cancel(tester, api, button: 'CANCEL THIS ORDER', confirm: 'Cancel order');

    expect(find.text('Order FX10248 cancelled.'), findsOneWidget);
    expect(find.text('CANCEL THIS ORDER'), findsNothing);
    await settle(tester);
  });

  testWidgets('once processing starts the customer sends a request', (tester) async {
    final api = ScreenApi(order: const {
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
    final api = ScreenApi()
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

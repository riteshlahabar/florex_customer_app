import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/order_progress.dart';
import 'package:customer_florex_app/features/orders/domain/order_repository.dart';
import 'package:customer_florex_app/features/orders/presentation/current_orders_view_model.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/app_harness.dart';
import '../../support/fake_adapter.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

class _MockHistory extends Mock implements OrderHistoryRepository {}

/// The "Current order" tab that replaced Account.
void main() {
  group('CurrentOrdersViewModel', () {
    test('reads only the active list, once, with no per-order tracking calls', () async {
      final history = _MockHistory();
      when(() => history.list(perPage: any(named: 'perPage'), scope: any(named: 'scope'))).thenAnswer(
        (_) async => Paged(
          items: [
            OrderSummary.fromJson({
              ...orderSummaryJson('FX1'),
              'status': 'dispatched',
              'delivery_slot_label': 'Morning',
              'items': [
                {
                  'product_name': 'Roses',
                  'quantity': 1,
                  'unit_price': money(49900),
                  'line_total': money(49900),
                },
              ],
              'timeline': [
                {'status': 'dispatched', 'status_label': 'Out for delivery', 'at': '24-12-2026 09:00'},
              ],
            }),
          ],
          meta: const PageMeta(currentPage: 1, lastPage: 1, total: 1),
        ),
      );
      final container = ProviderContainer.test(overrides: [orderHistoryRepositoryProvider.overrideWithValue(history)]);

      final active = await container.read(currentOrdersViewModelProvider.future);

      expect(active.single.orderNumber, 'FX1');
      expect(active.single.slotLabel, 'Morning');
      expect(active.single.lines.single.productName, 'Roses');
      expect(active.single.timeline.single.statusLabel, 'Out for delivery');
      verify(() => history.list(perPage: CurrentOrdersViewModel.pageSize, scope: OrderListScope.active)).called(1);
      verifyNever(() => history.tracking(any()));
    });

    test('a failed list is the screen\'s error, not an empty list', () async {
      final history = _MockHistory();
      when(() => history.list(perPage: any(named: 'perPage'), scope: any(named: 'scope')))
          .thenThrow(const NotFoundFailure());
      final container = ProviderContainer.test(
        retry: (_, _) => null,
        overrides: [orderHistoryRepositoryProvider.overrideWithValue(history)],
      );
      final sub = container.listen(currentOrdersViewModelProvider, (_, _) {});

      await expectLater(container.read(currentOrdersViewModelProvider.future), throwsA(isA<NotFoundFailure>()));
      expect(sub.read().hasError, isTrue);
    });
  });

  test('every API status maps onto the five steps', () {
    expect(OrderStage.of('awaiting_confirmation'), OrderStage.placed);
    expect(OrderStage.of('confirmed'), OrderStage.confirmed);
    expect(OrderStage.of('processing'), OrderStage.preparing);
    expect(OrderStage.of('packed'), OrderStage.preparing);
    expect(OrderStage.of('dispatched'), OrderStage.outForDelivery);
    expect(OrderStage.of('delivered'), OrderStage.delivered);
    expect(OrderStage.isActive('packed'), isTrue);
    for (final closed in ['delivered', 'cancelled', 'rejected', 'expired']) {
      expect(OrderStage.isActive(closed), isFalse, reason: closed);
    }
  });

  group('CurrentOrderScreen', () {
    testWidgets('an active order shows its status, steps, delivery, items and total', (tester) async {
      await AppHarness.open(tester, '/current-order');

      expect(find.text('ORDER FX10248'), findsOneWidget);
      expect(find.text('ORDER RECEIVED - AWAITING FLOREX CONFIRMATION'), findsOneWidget);
      for (final step in ['Placed', 'Confirmed', 'Preparing', 'Out for delivery', 'Delivered']) {
        expect(find.text(step), findsOneWidget, reason: '$step is missing from the progress rail');
      }
      expect(find.text('24-12-2026'), findsOneWidget);
      expect(find.text('Morning (9 AM - 12 PM)'), findsOneWidget);
      expect(find.text('Red Roses and White Lilies Premium Bouquet'), findsOneWidget);
      expect(find.text('Pay cash on delivery'), findsOneWidget);
      expect(find.text('₹2989'), findsOneWidget);
      expect(find.text('LATEST UPDATE'), findsOneWidget);
    });

    testWidgets('asks the server for active orders only and makes no tracking calls', (tester) async {
      final api = ScreenApi();
      await AppHarness.open(tester, '/current-order', api: api);

      final listQueries = [
        for (final (i, path) in api.gets.indexed)
          if (path == '/orders') api.queries[i],
      ];
      expect(listQueries, isNotEmpty);
      expect(listQueries.every((q) => q?['status'] == 'active'), isTrue);
      expect(api.gets.where((path) => path.startsWith('/orders/')), isEmpty);
      expect(find.text('Awaiting confirmation'), findsOneWidget, reason: 'the latest timeline entry');
    });

    testWidgets('tapping an order opens its details, and Back returns to the tab', (tester) async {
      final app = await AppHarness.open(tester, '/current-order');

      await tester.tap(find.text('VIEW ORDER DETAILS'));
      await AppHarness.settle(tester);
      expect(app.location, '/orders/FX10248');
      expect(find.text('Order timeline'), findsOneWidget);

      app.router.pop();
      await AppHarness.settle(tester);
      expect(app.location, '/current-order');
    });

    testWidgets('nothing on the way shows the empty state with a Shop button', (tester) async {
      final app = await AppHarness.open(tester, '/current-order', api: ScreenApi(order: const {'status': 'delivered'}));

      expect(find.text('No orders on the way'), findsOneWidget);
      await tester.tap(find.text('SHOP FLOWERS'));
      await AppHarness.settle(tester);
      expect(app.location, '/shop');
    });

    testWidgets('a guest is asked to sign in, not sent away', (tester) async {
      final app = await AppHarness.open(tester, '/current-order', signedIn: false);

      expect(app.location, '/current-order');
      expect(find.text('Sign in to track your order'), findsOneWidget);
    });

    testWidgets('pull to refresh reloads the orders', (tester) async {
      final api = ScreenApi();
      await AppHarness.open(tester, '/current-order', api: api);
      final before = api.gets.where((path) => path == '/orders').length;

      await tester.fling(find.text('TRACK YOUR FLOWERS'), const Offset(0, 500), 1500);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await AppHarness.settle(tester);

      expect(api.gets.where((path) => path == '/orders').length, greaterThan(before));
    });

    testWidgets('the bottom bar\'s order tab opens the screen', (tester) async {
      final app = await AppHarness.open(tester, '/home');

      await tester.tap(find.text('My order'));
      await AppHarness.settle(tester);

      expect(app.location, '/current-order');
      expect(find.text('ORDER FX10248'), findsOneWidget);
    });
  });
}

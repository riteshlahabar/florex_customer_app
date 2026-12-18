import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/orders/data/order_repository_impl.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/order_repository.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:customer_florex_app/features/orders/presentation/order_view_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

class _MockApi extends Mock implements ApiClient {}

class _MockHistory extends Mock implements OrderHistoryRepository {}

Paged<OrderSummary> _page(List<String> numbers) => Paged(
      items: [for (final n in numbers) OrderSummary.fromJson(orderSummaryJson(n))],
      meta: PageMeta(currentPage: 1, lastPage: 1, total: numbers.length),
    );

/// Order history searches on the server (`?q=`), debounced in the view-model.
void main() {
  group('OrderRepositoryImpl.list', () {
    late _MockApi api;

    setUp(() {
      api = _MockApi();
      when(() => api.get('/orders', query: any(named: 'query'))).thenAnswer((_) async => ok(const <Object>[]));
    });

    test('sends status=active and a trimmed search term', () async {
      await OrderRepositoryImpl(api).list(perPage: 60, scope: OrderListScope.active, search: '  FX12 ');

      verify(() => api.get('/orders', query: {'page': 1, 'per_page': 60, 'status': 'active', 'q': 'FX12'})).called(1);
    });

    test('leaves out an empty search and no scope', () async {
      await OrderRepositoryImpl(api).list(page: 2, search: '   ');

      verify(() => api.get('/orders', query: {'page': 2})).called(1);
    });

    test('parses the list extras: slot, items and timeline', () async {
      when(() => api.get('/orders', query: any(named: 'query'))).thenAnswer(
        (_) async => ok([
          {
            ...orderSummaryJson('FX1'),
            'delivery_slot_label': 'Evening',
            'items': [
              {'product_name': 'Lilies', 'quantity': 2, 'unit_price': {'paise': 100, 'display': '₹1'}, 'line_total': {'paise': 200, 'display': '₹2'}},
            ],
            'timeline': [
              {'status': 'confirmed', 'status_label': 'Confirmed', 'at': '01-12-2026 10:00'},
            ],
          },
        ]),
      );

      final order = (await OrderRepositoryImpl(api).list()).items.single;

      expect(order.slotLabel, 'Evening');
      expect(order.lines.single.quantity, 2);
      expect(order.timeline.single.statusLabel, 'Confirmed');
    });
  });

  group('order search view-model', () {
    late _MockHistory history;

    setUp(() {
      history = _MockHistory();
      when(() => history.list(page: any(named: 'page'), search: any(named: 'search'))).thenAnswer(
        (call) async => call.namedArguments[#search] == 'FX9' ? _page(['FX9']) : _page(['FX1', 'FX2']),
      );
    });

    test('typing is debounced into one server search', () async {
      final container = ProviderContainer.test(overrides: [orderHistoryRepositoryProvider.overrideWithValue(history)]);
      final list = container.listen(ordersListViewModelProvider, (_, _) {});
      await container.read(ordersListViewModelProvider.future);

      final search = container.read(orderSearchViewModelProvider.notifier);
      for (final text in ['F', 'FX', 'FX9 ']) {
        search.search(text);
      }
      await Future<void>.delayed(OrderSearchViewModel.debounce + const Duration(milliseconds: 50));
      await container.read(ordersListViewModelProvider.future);

      expect(list.read().value!.items.map((o) => o.orderNumber), ['FX9']);
      verify(() => history.list(page: 1, search: 'FX9')).called(1);
      verifyNever(() => history.list(page: 1, search: 'F'));
      verifyNever(() => history.list(page: 1, search: 'FX'));
    });

    test('clearing the box lists every order again', () async {
      final container = ProviderContainer.test(overrides: [orderHistoryRepositoryProvider.overrideWithValue(history)]);
      final list = container.listen(ordersListViewModelProvider, (_, _) {});
      final search = container.read(orderSearchViewModelProvider.notifier)..search('FX9');
      await Future<void>.delayed(OrderSearchViewModel.debounce + const Duration(milliseconds: 50));
      await container.read(ordersListViewModelProvider.future);

      search.search('');
      await Future<void>.delayed(OrderSearchViewModel.debounce + const Duration(milliseconds: 50));
      await container.read(ordersListViewModelProvider.future);

      expect(list.read().value!.items.map((o) => o.orderNumber), ['FX1', 'FX2']);
      verify(() => history.list(page: 1)).called(2);
    });
  });

  testWidgets('the history screen sends the search to the server and says when nothing matches', (tester) async {
    final api = ScreenApi();
    await AppHarness.open(tester, '/orders', api: api);

    await tester.enterText(find.byType(TextField), 'ZZ99');
    await tester.pump(OrderSearchViewModel.debounce + const Duration(milliseconds: 50));
    await AppHarness.settle(tester);

    expect(api.queries.last?['q'], 'ZZ99');
    expect(find.text('No matching order'), findsOneWidget);
  });
}

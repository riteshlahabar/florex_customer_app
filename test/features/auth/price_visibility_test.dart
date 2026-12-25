import 'package:customer_florex_app/core/error/failure.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/auth/presentation/session_view_model.dart';
import 'package:customer_florex_app/features/catalog/domain/product_query.dart';
import 'package:customer_florex_app/features/catalog/presentation/shop_filters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

/// A server that still sends every price, whoever asks: what these tests check
/// is that the app shows none of them on its own account.
class _LeakyApi extends ScreenApi {
  bool isOffline = false;

  /// What adding to the cart answers.
  Failure? addFailure;

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async {
    if (isOffline) throw const NotFoundFailure('Offline.');
    return super.get(path, query: query);
  }

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) async {
    if (path == '/cart/items') {
      if (addFailure case final Failure failure) throw failure;
      return get('/cart');
    }
    return super.post(path, body: body, query: query);
  }
}

void main() {
  final prices = find.textContaining('₹', findRichText: true, skipOffstage: false);
  final buying = find.byWidgetPredicate(
    (widget) => widget is Text && {'ADD TO CART', 'ADD +', 'BUY NOW'}.any((label) => widget.data?.toUpperCase().startsWith(label) ?? false),
    skipOffstage: false,
  );

  const browsing = [Routes.home, Routes.shop, Routes.offers, '/product/red-roses', Routes.cart];

  for (final location in browsing) {
    testWidgets('$location shows an approved customer prices', (tester) async {
      await AppHarness.open(tester, location, api: _LeakyApi());

      expect(prices, findsWidgets);
      await AppHarness.drainProductTimer(tester);
    });

    testWidgets('$location shows a guest no price and no way to buy', (tester) async {
      final api = _LeakyApi();
      await AppHarness.open(tester, location, api: api, signedIn: false);

      expect(prices, findsNothing);
      expect(buying, findsNothing);
      expect(api.gets, isNot(contains('/cart')), reason: 'a guest has no cart to ask for');
      await AppHarness.drainProductTimer(tester);
    });

    for (final status in ['pending', 'suspended']) {
      testWidgets('$location shows a $status customer no price and no way to buy', (tester) async {
        final api = _LeakyApi()..me = closedUserJson(status);
        await AppHarness.open(tester, location, api: api);

        expect(prices, findsNothing);
        expect(buying, findsNothing);
        expect(api.gets, isNot(contains('/cart')));
        await AppHarness.drainProductTimer(tester);
      });
    }
  }

  testWidgets('the wishlist of a customer not approved has no prices', (tester) async {
    await AppHarness.open(tester, Routes.wishlist, api: _LeakyApi()..me = closedUserJson('pending'));

    expect(find.text('Marigold Garland'), findsOneWidget);
    expect(prices, findsNothing);
    expect(buying, findsNothing);
  });

  testWidgets('a guest who goes to buy is sent to sign-in', (tester) async {
    final guest = await AppHarness.open(tester, Routes.shop, api: _LeakyApi(), signedIn: false);
    await tester.tap(find.text('SIGN IN').first);
    await AppHarness.settle(tester);
    expect(guest.location, Routes.signIn);
  });

  testWidgets('a customer not approved is sent to the account status instead of buying', (tester) async {
    final app = await AppHarness.open(tester, Routes.shop, api: _LeakyApi()..me = closedUserJson('pending'));
    await tester.tap(find.text('VIEW STATUS').first);
    await AppHarness.settle(tester);
    expect(app.location, Routes.approval);
  });

  testWidgets('a session that ended while adding to the cart leads to sign-in', (tester) async {
    final api = _LeakyApi()..addFailure = const UnauthenticatedFailure();
    final app = await AppHarness.open(tester, Routes.shop, api: api);

    await tester.tap(find.text('ADD TO CART').first);
    await AppHarness.settle(tester);

    expect(app.location, Routes.signIn);
  });

  for (final isOffline in [false, true]) {
    testWidgets('signing out takes every price away${isOffline ? ', also with no connection' : ''}', (tester) async {
      final api = _LeakyApi();
      final app = await AppHarness.open(tester, Routes.shop, api: api);
      expect(prices, findsWidgets);
      final asked = api.gets.where((path) => path == '/products').length;

      api.isOffline = isOffline;
      await app.container.read(sessionViewModelProvider.notifier).signOut();
      await tester.pump();
      expect(prices, findsNothing, reason: 'not even while the list loads again');
      await AppHarness.settle(tester);
      expect(prices, findsNothing);
      if (!isOffline) expect(api.gets.where((path) => path == '/products').length, asked + 1);

      for (final location in [Routes.home, Routes.cart]) {
        app.router.go(location);
        await AppHarness.settle(tester);
        expect(prices, findsNothing, reason: location);
      }
    });
  }

  testWidgets('an approval brings the prices without a restart', (tester) async {
    final api = _LeakyApi()..me = closedUserJson('pending');
    final app = await AppHarness.open(tester, Routes.shop, api: api);
    expect(prices, findsNothing);

    api.me = userJson();
    await app.container.read(sessionViewModelProvider.notifier).refreshUser();
    await AppHarness.settle(tester);

    expect(prices, findsWidgets);
  });

  testWidgets('sorting by price is offered only with prices, and does not outlive them', (tester) async {
    final app = await AppHarness.open(tester, Routes.shop, api: _LeakyApi());
    List<ProductSort?> offered() => [
          for (final item in tester.widget<DropdownButton<ProductSort>>(find.byType(DropdownButton<ProductSort>)).items!)
            item.value,
        ];
    expect(offered(), ProductSort.values);

    app.container.read(shopFiltersProvider.notifier)
      ..setCategory(2)
      ..setSort(ProductSort.priceLow);
    await AppHarness.settle(tester);
    await app.container.read(sessionViewModelProvider.notifier).signOut();
    await AppHarness.settle(tester);

    expect(offered().any((sort) => sort!.isByPrice), isFalse);
    final filters = app.container.read(shopFiltersProvider);
    expect(filters.sort, ProductSort.featured);
    expect(filters.categoryId, 2, reason: 'only the sort goes');
  });
}

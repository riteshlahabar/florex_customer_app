import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/catalog/domain/product.dart';
import 'package:customer_florex_app/features/catalog/domain/product_card.dart';
import 'package:customer_florex_app/features/catalog/domain/product_label.dart';
import 'package:customer_florex_app/features/catalog/presentation/widgets/product_facts.dart';
import 'package:customer_florex_app/features/catalog/presentation/widgets/stock_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/screen_api.dart';

Widget _app(Widget child) => MaterialApp(theme: AppTheme.build(), home: Scaffold(body: child));

ProductCard _card({String? stockStatus, bool inStock = true, bool available = true}) => ProductCard.fromJson({
      'id': 1,
      'name': 'Red Roses',
      'slug': 'red-roses',
      'is_available': available,
      'is_in_stock': inStock,
      'stock_status': ?stockStatus,
    });

Product _product([Map<String, dynamic> more = const {}]) =>
    Product.fromJson({'id': 1, 'name': 'Red Roses', 'slug': 'red-roses', 'sku': 'RR', 'is_available': true, ...more});

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await AppHarness.settle(tester);
}

/// Low stock, what the flower is, and how many of an option to buy.
void main() {
  group('low stock', () {
    testWidgets('a card says so, unless the product cannot be bought at all', (tester) async {
      Future<void> show(ProductCard card) => tester.pumpWidget(_app(StockBadge(card)));

      await show(_card(stockStatus: 'low_stock'));
      expect(find.text('LOW STOCK'), findsOneWidget);

      await show(_card(stockStatus: 'low_stock', available: false));
      expect(find.text('LOW STOCK'), findsNothing);
      expect(find.text('SOLD OUT'), findsOneWidget);

      await show(_card(stockStatus: 'out_of_stock', inStock: false));
      expect(find.text('OUT OF STOCK'), findsOneWidget);

      for (final plenty in [_card(stockStatus: 'in_stock'), _card(), _card(stockStatus: 'something_new')]) {
        await show(plenty);
        expect(find.byType(Text), findsNothing);
      }
    });

    testWidgets('the product page says it for the product and for the option, never how many', (tester) async {
      await AppHarness.open(tester, Routes.productOf('red-roses'));

      expect(find.byType(LowStockPill), findsOneWidget);
      // The option "Deluxe", the only one that is low.
      expect(find.text('Low stock'), findsOneWidget);
      await AppHarness.drainProductTimer(tester);
    });
  });

  group('what the flower is', () {
    test('reads the labels it knows, in the website\'s order', () {
      expect(
        _product({'labels': ['best_selling', 'on_the_moon', 'seasonal']}).labels,
        [ProductLabel.seasonal, ProductLabel.bestSelling],
      );
      expect(_product({'labels': null}).labels, isEmpty);
    });

    testWidgets('shows the labels and the details that are filled in', (tester) async {
      await tester.pumpWidget(
        _app(ProductFacts(product: _product({'flower_type': 'Rose', 'variety': ' ', 'grade': 'Premium', 'labels': ['popular']}))),
      );

      expect(find.text('POPULAR'), findsOneWidget);
      expect(find.text('Flower type: Rose', findRichText: true), findsOneWidget);
      expect(find.text('Grade: Premium', findRichText: true), findsOneWidget);
      expect(find.textContaining('Variety', findRichText: true), findsNothing);
    });

    testWidgets('takes no room when nothing is filled in', (tester) async {
      await tester.pumpWidget(_app(Center(child: ProductFacts(product: _product()))));

      expect(tester.getSize(find.byType(ProductFacts)).width, 0);
      expect(find.byType(Text), findsNothing);
    });
  });

  group('the quantity', () {
    testWidgets('follows the chosen option, and that many go in the cart', (tester) async {
      final api = ScreenApi();
      await AppHarness.open(tester, Routes.productOf('red-roses'), api: api, height: 3600);
      final plus = find.byTooltip('Increase quantity');
      final minus = find.byTooltip('Decrease quantity');

      // The first option: any quantity from one.
      await _tap(tester, minus);
      await _tap(tester, plus);
      await _tap(tester, plus);
      expect(find.text('3'), findsOneWidget);

      // Deluxe: three is not one it is sold in, so its minimum.
      await _tap(tester, find.text('Deluxe'));
      expect(find.text('10'), findsOneWidget);
      expect(find.text('Minimum 10, then in steps of 5. 12 stems in each piece.'), findsOneWidget);

      await _tap(tester, minus);
      await _tap(tester, plus);
      expect(find.text('15'), findsOneWidget);

      await _tap(tester, find.text('ADD TO CART'));
      expect(api.posted['/cart/items'], {'variant_id': 2, 'quantity': 15});
      await AppHarness.drainProductTimer(tester);
    });

    testWidgets('a guest, who cannot buy, is not asked for one', (tester) async {
      await AppHarness.open(tester, Routes.productOf('red-roses'), signedIn: false, height: 3600);

      expect(find.byTooltip('Increase quantity'), findsNothing);
      expect(find.textContaining('Minimum 10'), findsNothing);
      await AppHarness.drainProductTimer(tester);
    });
  });
}

import 'package:customer_florex_app/core/json/json_reader.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/cart/domain/cart.dart';
import 'package:customer_florex_app/features/cart/presentation/widgets/cart_line_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

/// The product page with a bundle, a kg and an unlabelled (piece) variant.
class _UnitsApi extends ScreenApi {
  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async {
    final response = await super.get(path, query: query);
    if (!path.startsWith('/products/')) return response;
    final detail = response.object;
    final product = detail.obj('product');
    const units = [
      {'unit': 'bundle', 'unit_label': 'bundle', 'unit_label_plural': 'bundles'},
      {'unit': 'kg', 'unit_label': 'kg', 'unit_label_plural': 'kg'},
      <String, String>{},
    ];
    return ok({
      ...detail,
      'product': {
        ...product,
        'variants': [
          for (final (i, v) in (product['variants'] as List).indexed) {...(v as Map<String, dynamic>), ...units[i]},
        ],
      },
    });
  }
}

void main() {
  testWidgets('the product page prices the chosen variant per its unit', (tester) async {
    await AppHarness.open(tester, '/product/red-roses', api: _UnitsApi());

    // The headline and the first tile, for the default (bundle) variant.
    expect(find.text('₹1499 / bundle'), findsNWidgets(2));
    expect(find.text('₹1499 / kg'), findsOneWidget);
    expect(find.text('₹1499 / piece'), findsOneWidget);

    await tester.tap(find.text('Two dozen stems'));
    await tester.pump();
    expect(find.text('₹1499 / kg'), findsNWidgets(2));
    expect(find.text('₹1499 / bundle'), findsOneWidget);

    await tester.pump(const Duration(minutes: 3)); // productDetailProvider's keep-alive timer.
  });

  testWidgets('a cart line shows its unit price and quantity in that unit', (tester) async {
    final json = cartJson(itemCount: 2);
    final item = (json['items'] as List).cast<Map<String, dynamic>>().first;
    item['variant'] = {...item.obj('variant'), 'unit': 'bundle', 'unit_label': 'bundle', 'unit_label_plural': 'bundles'};
    final line = Cart.fromJson(json).lines.single;

    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(body: CartLineTile(line: line, onQuantityChanged: (_) {}, onRemove: () {})),
    ));

    expect(find.text('₹499 / bundle'), findsOneWidget);
    expect(find.text('2 bundles · ₹998'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

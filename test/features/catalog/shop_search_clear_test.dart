import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:customer_florex_app/features/catalog/presentation/shop_filters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

void main() {
  testWidgets('clearing the filters empties the search box as well as the search', (tester) async {
    final app = await AppHarness.open(tester, Routes.shop);
    final box = find.byType(TextField).first;

    Future<void> searchAndClear(Future<void> Function() clear) async {
      await tester.enterText(box, 'rose');
      await AppHarness.settle(tester);
      expect(app.container.read(shopFiltersProvider).search, 'rose');
      expect(tester.widget<TextField>(box).controller!.text, 'rose');

      await clear();
      await AppHarness.settle(tester);
      expect(app.container.read(shopFiltersProvider).search, isNull);
      expect(tester.widget<TextField>(box).controller!.text, isEmpty);
    }

    await searchAndClear(() => tester.tap(find.text('Clear')));
    await searchAndClear(() async {
      await tester.tap(find.textContaining('Filters'));
      await AppHarness.settle(tester);
      await tester.tap(find.text('CLEAR ALL'));
    });
  });
}

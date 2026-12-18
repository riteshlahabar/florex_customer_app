import 'package:customer_florex_app/features/app/presentation/router/app_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

/// Android's system Back over the real router: a tab other than Home goes
/// Home, a pushed screen is popped, and only Back on Home leaves the app.
void main() {
  /// Presses system Back; true when the app asked to close
  /// (`SystemNavigator.pop`).
  Future<bool> pressBack(WidgetTester tester) async {
    var exited = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exited = true;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.binding.handlePopRoute();
    await AppHarness.settle(tester);
    return exited;
  }

  for (final tab in [Routes.shop, Routes.wishlist, Routes.cart, Routes.currentOrder]) {
    testWidgets('Back on $tab goes to Home instead of closing the app', (tester) async {
      final app = await AppHarness.open(tester, tab);

      final exited = await pressBack(tester);

      expect(exited, isFalse, reason: 'Back on a tab must not close the app');
      expect(app.location, Routes.home);
    });
  }

  testWidgets('Back on Home closes the app', (tester) async {
    final app = await AppHarness.open(tester, Routes.home);

    expect(await pressBack(tester), isTrue);
    expect(app.location, Routes.home);
  });

  testWidgets('Back on a screen pushed over a tab pops it, back to that tab', (tester) async {
    final app = await AppHarness.open(tester, Routes.wishlist);
    app.router.push(Routes.categories);
    await AppHarness.settle(tester);
    expect(app.location, Routes.categories);

    expect(await pressBack(tester), isFalse);
    expect(app.location, Routes.wishlist);

    // And once more: from the Wishlist tab to Home, still inside the app.
    expect(await pressBack(tester), isFalse);
    expect(app.location, Routes.home);
  });
}

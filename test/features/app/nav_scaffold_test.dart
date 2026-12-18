import 'package:customer_florex_app/features/app/presentation/widgets/nav_scaffold.dart';
import 'package:customer_florex_app/features/app/presentation/widgets/nav_tabs.dart';
import 'package:customer_florex_app/features/cart/presentation/cart_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// The bottom bar on screens pushed over the tabs.
///
/// A pushed screen used to have no bar at all, so these check the three things
/// that make it worth having: it is there, it says which tab the screen
/// belongs under, and tapping a tab leaves the pushed screen rather than
/// stacking another copy of the tab on top of it.
void main() {
  Future<GoRouter> pump(WidgetTester tester, {int cartCount = 0}) async {
    final router = GoRouter(
      initialLocation: '/product/roses',
      routes: [
        GoRoute(
          path: '/product/:slug',
          builder: (_, state) => NavScaffold(
            tab: NavTab.shop,
            child: Scaffold(body: Text('product ${state.pathParameters['slug']}')),
          ),
        ),
        for (final tab in NavTab.values)
          GoRoute(
            path: tab.route,
            builder: (_, _) => Scaffold(body: Text('${tab.name} tab')),
          ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [cartCountProvider.overrideWithValue(cartCount)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    return router;
  }

  testWidgets('a pushed screen shows the bar with every tab', (tester) async {
    await pump(tester);

    expect(find.text('product roses'), findsOneWidget);

    for (final tab in NavTab.values) {
      expect(find.text(tab.label), findsOneWidget, reason: '${tab.label} is missing from the bar');
    }
  });

  testWidgets('the tab the screen belongs under is the selected one', (tester) async {
    await pump(tester);

    /// The bar marks the active tab with `Semantics(selected:)`, which is what
    /// a screen reader announces - asserted here instead of the pill's colour,
    /// so restyling the bar does not fail this test.
    bool isSelected(NavTab tab) {
      final finder = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == tab.label,
      );
      expect(finder, findsOneWidget, reason: '${tab.label} is missing from the bar');

      return tester.widget<Semantics>(finder).properties.selected ?? false;
    }

    expect(isSelected(NavTab.shop), isTrue, reason: 'a product belongs under Shop');
    expect(isSelected(NavTab.currentOrder), isFalse);
    expect(isSelected(NavTab.home), isFalse);
  });

  testWidgets('tapping a tab leaves the pushed screen for that tab', (tester) async {
    final router = await pump(tester);

    await tester.tap(find.text(NavTab.currentOrder.label));
    await tester.pumpAndSettle();

    expect(find.text('currentOrder tab'), findsOneWidget);
    expect(find.text('product roses'), findsNothing);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      NavTab.currentOrder.route,
      reason: 'the bar must go to the tab, not push it over the product',
    );
  });

  testWidgets('the cart badge is on the bar of a pushed screen too', (tester) async {
    await pump(tester, cartCount: 3);

    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('a count over nine is shortened rather than overflowing', (tester) async {
    await pump(tester, cartCount: 12);

    expect(find.text('9+'), findsOneWidget);
  });

  /// Regression: the keyboard inset used to reach the inner Scaffold as well,
  /// so the page shrank for the keyboard twice and a form above it went blank.
  testWidgets('the keyboard shrinks the pushed screen once, not twice', (tester) async {
    const keyboard = 300.0;
    double? bodyHeight;

    tester.view.viewInsets = FakeViewPadding(bottom: keyboard * tester.view.devicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => NavScaffold(
            tab: NavTab.cart,
            child: Scaffold(
              body: LayoutBuilder(
                builder: (_, constraints) {
                  bodyHeight = constraints.maxHeight;
                  return ListView(children: const [TextField(), TextField()]);
                },
              ),
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [cartCountProvider.overrideWithValue(0)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final screenHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(bodyHeight, screenHeight - keyboard,
        reason: 'the page should sit directly above the keyboard, with no gap');
    expect(find.byType(TextField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}

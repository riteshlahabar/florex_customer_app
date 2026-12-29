import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/network/api_response.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_bottom_nav.dart';
import 'package:customer_florex_app/core/presentation/retry_policy.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_router.dart';
import 'package:customer_florex_app/features/app/presentation/widgets/nav_scaffold.dart';
import 'package:customer_florex_app/features/app/presentation/widgets/nav_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

/// Answers anything, so a screen renders its chrome even where this test has
/// no interest in its data. A path it does not know gets an empty object,
/// which a screen shows as its own empty or error state - the bottom bar is
/// what is being asserted, not the body.
class AnyApi implements ApiClient {
  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) async {
    if (path == '/me') return ok(userJson());
    if (path.startsWith('/cart')) return ok(cartJson(itemCount: 2));
    return ok(const <String, dynamic>{});
  }

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) async =>
      ok(const <String, dynamic>{});

  @override
  Future<ApiResponse> patch(String path, {Object? body, Map<String, dynamic>? query}) async =>
      ok(const <String, dynamic>{});

  @override
  Future<ApiResponse> delete(String path, {Map<String, dynamic>? query}) async =>
      ok(const <String, dynamic>{});
}

/// The bottom bar over the **real** route table.
///
/// `nav_scaffold_test.dart` proves the wrapper works; this proves every route
/// in `app_router.dart` actually got one, so a screen added later without its
/// tab fails here rather than shipping with no bar.
void main() {
  /// Signed in, because `accessRedirect` sends a guest away from checkout,
  /// orders and the profile - and those are exactly the pushed screens.
  Future<void> openAt(WidgetTester tester, String location) async {
    final store = InMemorySecureStore();
    await SecureSessionStore(store).save(
      StoredSession(token: 'test-token', expiresAt: DateTime.now().add(const Duration(days: 30))),
    );

    final container = ProviderContainer(
      // The same policy main.dart runs with: a screen whose stub data does not
      // parse must fail once, not be retried on a timer that outlives the test.
      retry: retryOnlyNetworkFailures,
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(AnyApi()),
      ],
    );
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);
    router.go(location);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    // Not pumpAndSettle: a screen may hold a loading indicator that never
    // settles while its data is a stub.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// `productDetailProvider` keeps its slug alive for two minutes on purpose,
  /// with a `Future.delayed` that `ignore()` does not cancel. Left pending,
  /// flutter_test fails the test for a timer outliving the tree - so it is run
  /// out here, after the assertions.
  Future<void> drainKeepAliveTimers(WidgetTester tester) async {
    await tester.pump(const Duration(minutes: 2, seconds: 1));
    // And once more for the zero-duration timers that pump itself sets off.
    await tester.pump();
  }

  /// The label of the tab the bar is showing as active.
  ///
  /// Scoped to inside [FlorexBottomNav] on purpose: the shell keeps all five
  /// tab screens alive, and some of them hold selected widgets of their own.
  String litTab(WidgetTester tester) {
    final finder = find.descendant(
      of: find.byType(FlorexBottomNav),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.selected == true,
      ),
    );
    expect(finder, findsOneWidget, reason: 'exactly one tab should be lit');

    return tester.widget<Semantics>(finder).properties.label ?? '';
  }

  void expectBarOn(WidgetTester tester, NavTab? tab, String location) {
    expect(
      find.byType(NavScaffold),
      findsOneWidget,
      reason: '$location has no bottom bar',
    );

    if (tab == null) {
      // A drawer screen belongs to no tab, so the bar lights none.
      final lit = find.descendant(
        of: find.byType(FlorexBottomNav),
        matching: find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.selected == true),
      );
      expect(lit, findsNothing, reason: '$location should light no tab');
      return;
    }
    expect(litTab(tester), tab.label, reason: '$location should keep ${tab.label} lit');
  }

  /// Every screen pushed over the tabs, and the tab it belongs under (null:
  /// a drawer screen, under none).
  const pushed = <String, NavTab?>{
    '/categories': NavTab.shop,
    '/search': NavTab.shop,
    '/offers': NavTab.shop,
    '/category/roses': NavTab.shop,
    '/product/red-roses': NavTab.shop,
    '/review/red-roses': NavTab.shop,
    '/question/red-roses': NavTab.shop,
    '/report/red-roses/review/3': NavTab.shop,
    '/checkout/address': NavTab.cart,
    '/checkout/address/new': NavTab.cart,
    '/checkout/schedule': NavTab.cart,
    '/checkout/payment': NavTab.cart,
    '/order-placed/FX10248': NavTab.cart,
    '/orders': NavTab.currentOrder,
    '/orders/FX10248': NavTab.currentOrder,
    '/account/profile': null,
    '/account/approval': null,
    '/account/delete': null,
    '/account/addresses': null,
    '/account/addresses/new': null,
    '/account/notifications': null,
    '/account/help': null,
    '/page/about': null,
  };

  for (final entry in pushed.entries) {
    testWidgets('${entry.key} has the bar, under ${entry.value?.label ?? 'no tab'}', (tester) async {
      await openAt(tester, entry.key);
      expectBarOn(tester, entry.value, entry.key);
      await drainKeepAliveTimers(tester);
    });
  }

  for (final tab in NavTab.values) {
    testWidgets('the ${tab.label} tab itself still has the bar', (tester) async {
      await openAt(tester, tab.route);

      expect(find.byType(FlorexBottomNav), findsOneWidget, reason: '${tab.route} lost the bar');
      expect(
        find.byType(NavScaffold),
        findsNothing,
        reason: 'a tab is drawn by TabShell, not wrapped in NavScaffold',
      );
      expect(litTab(tester), tab.label, reason: '${tab.route} should light its own tab');

      await drainKeepAliveTimers(tester);
    });
  }

  testWidgets('the sign-in screen has no bar', (tester) async {
    await openAt(tester, '/sign-in');

    // Nothing to navigate to before signing in, so the bar would only offer
    // dead ends.
    expect(find.byType(FlorexBottomNav), findsNothing);
    expect(find.byType(NavScaffold), findsNothing);
  });
}

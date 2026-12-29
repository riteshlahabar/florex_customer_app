import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/network/api_client.dart';
import 'package:customer_florex_app/core/presentation/retry_policy.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'screen_api.dart';

/// The whole app - real router, real view-models - over a fake API, on a
/// tall phone-sized view so a screen's content is laid out without scrolling;
/// `height` makes it taller for the longest pages.
class AppHarness {
  AppHarness._(this.container);

  final ProviderContainer container;

  GoRouter get router => container.read(appRouterProvider);

  /// The path on top, pushed screens included.
  String get location => router.state.uri.path;

  static Future<AppHarness> open(
    WidgetTester tester,
    String location, {
    ApiClient? api,
    bool signedIn = true,
    List<Override> overrides = const [],
    double height = 1800,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(430, height);
    addTearDown(tester.view.reset);

    final store = InMemorySecureStore();
    if (signedIn) {
      await SecureSessionStore(store).save(
        StoredSession(token: 'test-token', expiresAt: DateTime.now().add(const Duration(days: 30))),
      );
    }
    final container = ProviderContainer(
      retry: retryOnlyNetworkFailures,
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(api ?? ScreenApi()),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);

    final harness = AppHarness._(container);
    harness.router.go(location);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: MaterialApp.router(routerConfig: harness.router)),
    );
    await settle(tester);
    return harness;
  }

  /// Runs out the product page's two-minute keep-alive timer, so a test that
  /// opened a product ends with no timer pending.
  static Future<void> drainProductTimer(WidgetTester tester) async {
    await tester.pump(const Duration(minutes: 2, seconds: 1));
    await tester.pump();
  }

  /// Lets the fake calls finish and animations run, without waiting on a
  /// spinner that never stops.
  static Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

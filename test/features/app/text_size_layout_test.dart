import 'dart:io';

import 'package:customer_florex_app/core/di/core_providers.dart';
import 'package:customer_florex_app/core/presentation/retry_policy.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_bottom_nav.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_buttons.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:customer_florex_app/core/theme/app_theme.dart';
import 'package:customer_florex_app/features/addresses/domain/address.dart';
import 'package:customer_florex_app/features/app/presentation/router/app_router.dart';
import 'package:customer_florex_app/features/catalog/presentation/widgets/filter_sheet.dart';
import 'package:customer_florex_app/features/delivery/domain/delivery_models.dart';
import 'package:customer_florex_app/features/orders/domain/order.dart';
import 'package:customer_florex_app/features/orders/domain/payment_gateway.dart';
import 'package:customer_florex_app/features/orders/presentation/checkout_draft.dart';
import 'package:customer_florex_app/features/orders/presentation/order_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';
import '../../support/screen_api.dart';

/// Every screen, with the bundled fonts, on a small phone and a wide one, at
/// the normal text size and at 1.3.
///
/// A RenderFlex overflow fails a widget test by itself. On top of that, at the
/// normal size, no text may be drawn under 11px or cut off.
void main() {
  setUpAll(() async {
    const fonts = {
      'DMSans': ['400Regular', '500Medium', '700Bold'],
      'PlayfairDisplay': ['500Medium', '600SemiBold', '700Bold'],
    };
    for (final MapEntry(key: family, value: faces) in fonts.entries) {
      final loader = FontLoader(family);
      for (final face in faces) {
        loader.addFont(
          File('assets/fonts/$family-$face.ttf').readAsBytes().then(ByteData.sublistView),
        );
      }
      await loader.load();
    }
  });

  Future<ProviderContainer> open(
    WidgetTester tester,
    String location, {
    required Size size,
    required double scale,
    ScreenApi? api,
    PaymentGateway? gateway,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final store = InMemorySecureStore();
    if (!location.startsWith('/sign') && location != '/welcome') {
      await SecureSessionStore(store).save(
        StoredSession(token: 'test-token', expiresAt: DateTime.now().add(const Duration(days: 30))),
      );
    }
    final container = ProviderContainer(
      retry: retryOnlyNetworkFailures,
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(api ?? ScreenApi()),
        if (gateway != null) paymentGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);
    container.read(checkoutDraftProvider.notifier)
      ..setAddress(Address.fromJson(ScreenApi.address))
      ..setSchedule(
        date: const DeliveryDate(display: '24-12-2026', iso: '2026-12-24'),
        slot: const DeliverySlot(
          id: 0,
          label: 'Morning (9 AM - 12 PM)',
          date: '24-12-2026',
          remaining: 4,
          isAvailable: true,
        ),
      );

    final router = container.read(appRouterProvider)..go(location);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.build(), routerConfig: router),
      ),
    );
    await settle(tester);
    return container;
  }

  /// Looks at each screenful from the top of the page to the bottom.
  Future<void> inspect(WidgetTester tester, {required double scale}) async {
    final problems = <String>{};
    void check() {
      if (scale == 1) problems.addAll(_unreadable(tester));
    }

    check();
    final page = tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .where((s) => s.position.axis == Axis.vertical && s.position.maxScrollExtent > 0)
        .firstOrNull;
    while (page != null && page.position.pixels < page.position.maxScrollExtent) {
      page.position.jumpTo((page.position.pixels + 400).clamp(0, page.position.maxScrollExtent));
      await tester.pump();
      check();
    }
    expect(problems, isEmpty);
  }

  /// Runs out the product page's two-minute keep-alive timer.
  Future<void> drain(WidgetTester tester) async {
    await tester.pump(const Duration(minutes: 2, seconds: 1));
    await tester.pump();
  }

  /// Each screen with a line only its loaded content shows, so a screen stuck
  /// on its error state cannot pass.
  const screens = {
    '/home': 'Favourites, freshly picked.',
    '/shop': 'Marigold Garland',
    '/product/red-roses': 'Red Roses and White Lilies Premium Bouquet',
    '/categories': 'Garlands',
    '/offers': 'Garlands',
    '/search': 'Need a little inspiration?',
    '/cart': 'Items in your cart',
    '/checkout/address': 'Your saved addresses',
    '/checkout/address/new': 'Address information',
    '/checkout/schedule': 'December 2026',
    '/checkout/payment': '01 · Customer information',
    '/order-placed/FX10248': 'FX10248',
    '/orders': 'FX10248',
    '/orders/FX10248': 'Order timeline',
    '/wishlist': 'Saved flowers',
    '/current-order': 'LATEST UPDATE',
    '/account': 'Personal details',
    '/account/profile': 'Personal details',
    '/account/addresses': 'Delivery address',
    '/account/notifications': 'Recent notifications',
    '/account/help': 'Frequently asked questions',
    '/page/about': 'FLOREX.',
    '/sign-in': 'Welcome back',
    '/sign-up': 'Create your account',
    '/sign-in/help': 'Signing in',
    '/welcome': 'FLOREX',
  };

  for (final size in const [Size(360, 740), Size(430, 932)]) {
    for (final scale in const [1.0, 1.3]) {
      group('${size.width.toInt()} wide at $scale', () {
        for (final MapEntry(key: location, value: content) in screens.entries) {
          testWidgets(location, (tester) async {
            await open(tester, location, size: size, scale: scale);
            if (location != '/welcome') {
              expect(find.text(content, skipOffstage: false), findsWidgets);
            }
            await inspect(tester, scale: scale);
            await drain(tester);
          });
        }

        testWidgets('the sign-in code step', (tester) async {
          await open(tester, '/sign-in', size: size, scale: scale);
          await tester.enterText(find.byType(TextField), 'priya@example.com');
          await tester.tap(find.text('SEND CODE'));
          await settle(tester);
          expect(find.text('Check your email'), findsOneWidget);
          await inspect(tester, scale: scale);
          await drain(tester);
        });

        testWidgets('search results', (tester) async {
          await open(tester, '/search', size: size, scale: scale);
          await tester.enterText(find.byType(TextField), 'roses');
          await settle(tester);
          expect(find.text('Search Results'), findsOneWidget);
          await inspect(tester, scale: scale);
        });

        testWidgets('the filter sheet', (tester) async {
          await open(tester, '/shop', size: size, scale: scale);
          showFilterSheet(tester.element(find.byType(FlorexBottomNav)));
          await settle(tester);
          expect(find.text('SHOW FLOWERS'), findsOneWidget);
          if (scale == 1) expect(_unreadable(tester), isEmpty);
        });

        testWidgets('checkout with both payment methods', (tester) async {
          await open(
            tester,
            '/checkout/payment',
            size: size,
            scale: scale,
            api: ScreenApi(paymentMethods: const [razorpayJson, codJson]),
            gateway: const _ReadyGateway(),
          );
          await scrollTo(tester, find.text('Choose how you want to pay.'));
          expect(find.text('Online (Razorpay)', skipOffstage: false), findsWidgets);
          expect(find.text('Cash on delivery', skipOffstage: false), findsWidgets);
          await inspect(tester, scale: scale);
        });

        testWidgets('checkout with no payment method', (tester) async {
          await open(tester, '/checkout/payment', size: size, scale: scale, api: ScreenApi(paymentMethods: const []));
          await scrollTo(tester, find.textContaining('No payment method is available'));
          await inspect(tester, scale: scale);
        });

        for (final MapEntry(key: state, value: order) in _cancellationStates.entries) {
          testWidgets('an order that is $state', (tester) async {
            await open(tester, '/orders/FX10248', size: size, scale: scale, api: ScreenApi(order: order));
            await inspect(tester, scale: scale);
          });
        }

        testWidgets('form errors on the address form', (tester) async {
          await open(tester, '/checkout/address/new', size: size, scale: scale);
          final save = find.text('SAVE ADDRESS');
          await tester.ensureVisible(save);
          await tester.pump();
          await tester.tap(save);
          await settle(tester);
          expect(find.textContaining('Please enter your'), findsWidgets);
          await inspect(tester, scale: scale);
        });
      });
    }
  }

  testWidgets('card buttons are drawn at full size on a small phone', (tester) async {
    await open(tester, '/shop', size: const Size(360, 740), scale: 1);

    final label = find.descendant(of: find.byType(CardActionButton), matching: find.text('ADD TO CART'));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: label.first, matching: find.byType(RichText)),
    );
    expect(paragraph.getTransformTo(null).getMaxScaleOnAxis(), moreOrLessEquals(1, epsilon: 0.01));
  });
}

Future<void> scrollTo(WidgetTester tester, Finder target) =>
    tester.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first);

/// Lets fakes answer and animations finish. Not `pumpAndSettle`: a blinking
/// cursor or a spinner never settles.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

class _ReadyGateway implements PaymentGateway {
  const _ReadyGateway();

  @override
  bool get isReady => true;

  @override
  Future<void> pay(Order order) async {}
}

const _cancellationStates = {
  'open to a cancellation request': {'status': 'processing', 'is_cancellable': false, 'can_request_cancellation': true},
  'waiting on a cancellation request': {
    'status': 'processing',
    'is_cancellable': false,
    'cancellation_requested_on': '13-12-2026 10:30',
  },
};

/// A long name on a product card ends in an ellipsis by design; the product page
/// shows it in full.
const _mayBeCut = {'Red Roses and White Lilies Premium Bouquet'};

/// Text on screen that is drawn below 11px, or that does not fit its box.
Iterable<String> _unreadable(WidgetTester tester) sync* {
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    final text = paragraph.text.toPlainText();
    final drawn = paragraph.getTransformTo(null).getMaxScaleOnAxis();

    var smallest = double.infinity;
    paragraph.text.visitChildren((span) {
      final style = span.style;
      if (style?.fontFamily?.contains('Icons') ?? false) return false;
      final size = style?.fontSize;
      if (size != null && size < smallest) smallest = size;
      return true;
    });
    if (smallest == double.infinity) continue;

    if (smallest * drawn < 10.95) yield '"$text" is drawn at ${(smallest * drawn).toStringAsFixed(1)}px';

    final isCut = paragraph.maxLines == 1
        ? paragraph.getMaxIntrinsicWidth(double.infinity) > paragraph.size.width + 0.5
        : paragraph.didExceedMaxLines;
    if (isCut && !_mayBeCut.contains(text)) yield '"$text" is cut off';
  }
}

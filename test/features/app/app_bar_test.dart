import 'package:customer_florex_app/core/presentation/widgets/florex_app_bar.dart';
import 'package:customer_florex_app/core/presentation/widgets/florex_logo.dart';
import 'package:customer_florex_app/features/auth/presentation/widgets/profile_avatar_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

/// The owner's header: on Home the customer's photo at the start, the menu at
/// the end, no logo, cart or wishlist; every other screen shows its own name.

void main() {
  Finder inHomeBar(Finder matching) => find.descendant(of: find.byType(FlorexAppBar), matching: matching);
  Finder inTitleBar(Finder matching) => find.descendant(of: find.byType(FlorexTitleBar), matching: matching);

  testWidgets('Home: avatar at the start, menu at the end, no logo, cart or wishlist', (tester) async {
    await AppHarness.open(tester, '/home');

    final avatar = inHomeBar(find.byType(ProfileAvatarButton));
    final menu = inHomeBar(find.byTooltip('Menu'));
    expect(avatar, findsOneWidget);
    expect(menu, findsOneWidget);
    expect(tester.getCenter(avatar).dx, lessThan(tester.getCenter(menu).dx));
    expect(tester.getCenter(menu).dx, greaterThan(tester.view.physicalSize.width / 2));

    expect(find.byType(FlorexLogo), findsNothing);
    expect(inHomeBar(find.byTooltip('Cart')), findsNothing);
    expect(inHomeBar(find.byTooltip('Wishlist')), findsNothing);
    expect(inHomeBar(find.text('PD')), findsOneWidget, reason: 'the signed-in customer\'s initials');
  });

  testWidgets('tapping the avatar opens Profile, and Back returns Home', (tester) async {
    final app = await AppHarness.open(tester, '/home');

    await tester.tap(inHomeBar(find.byType(ProfileAvatarButton)));
    await AppHarness.settle(tester);
    expect(app.location, '/account/profile');

    app.router.pop();
    await AppHarness.settle(tester);
    expect(app.location, '/home');
  });

  testWidgets('a guest sees a person avatar that opens Sign in', (tester) async {
    final app = await AppHarness.open(tester, '/home', signedIn: false);

    expect(inHomeBar(find.byIcon(Icons.person_outline)), findsOneWidget);
    await tester.tap(inHomeBar(find.byType(ProfileAvatarButton)));
    await AppHarness.settle(tester);
    expect(app.location, '/sign-in');
    expect(inTitleBar(find.text('Sign in')), findsOneWidget);
  });

  final titles = <String, String>{
    '/shop': 'Shop',
    '/cart': 'Cart',
    '/current-order': 'Current order',
    '/categories': 'Categories',
    '/category/garlands': 'Garlands',
    '/offers': 'Offers',
    '/orders/FX10248': 'Order FX10248',
    '/account/help': 'Help & FAQ',
    '/account/notifications': 'Notifications',
  };
  for (final MapEntry(key: route, value: title) in titles.entries) {
    testWidgets('$route is titled "$title", with no logo, cart or wishlist in the bar', (tester) async {
      await AppHarness.open(tester, route);

      expect(inTitleBar(find.text(title)), findsOneWidget);
      expect(find.byType(FlorexLogo), findsNothing);
      expect(inTitleBar(find.byTooltip('Cart')), findsNothing);
      expect(inTitleBar(find.byTooltip('Wishlist')), findsNothing);
    });
  }

  testWidgets('a product is titled by its name', (tester) async {
    await AppHarness.open(tester, '/product/red-roses');

    final title = tester.widget<Text>(inTitleBar(find.byType(Text)).first);
    expect(title.data, 'Red Roses and White Lilies Premium Bouquet');
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
    expect(inTitleBar(find.byTooltip('Back')), findsOneWidget);

    await AppHarness.drainProductTimer(tester);
  });

  testWidgets('a long title stays on one line on a 720px phone', (tester) async {
    await AppHarness.open(tester, '/home');
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(720, 1600);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          appBar: FlorexTitleBar(title: 'Red Roses and White Lilies Premium Bouquet with a very long name'),
        ),
      ),
    );

    expect(tester.takeException(), isNull, reason: 'no overflow');
  });
}

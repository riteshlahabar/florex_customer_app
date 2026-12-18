import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

/// The owner removed the benefit lines and the "Delivering to" line from home.
void main() {
  testWidgets('home shows its sections without the benefit lines or the location line', (tester) async {
    await AppHarness.open(tester, '/home');

    expect(find.text('Favourites, freshly picked.'), findsOneWidget, reason: 'home should have loaded');
    // ScreenApi serves a usp_badges section; the app must not draw it.
    expect(find.text('Beautifully planned, never rushed'), findsNothing);
    for (final label in ['Curated flower selection', 'Advance booking', 'Nashik delivery', 'Secure prepaid checkout']) {
      expect(find.text(label), findsNothing);
    }
    expect(find.textContaining('DELIVERING TO', findRichText: true), findsNothing);
    expect(find.textContaining('Nashik, Maharashtra', findRichText: true), findsNothing);
  });

  testWidgets('the home header has the menu button and no Account', (tester) async {
    await AppHarness.open(tester, '/home');

    expect(find.byTooltip('Menu'), findsOneWidget);
    expect(find.byTooltip('Account'), findsNothing);
    expect(find.text('Account'), findsNothing);
  });

  for (final route in ['/home', '/cart']) {
    testWidgets('the $route top bar keeps wishlist (and cart) but has no profile icon', (tester) async {
      await AppHarness.open(tester, route);

      expect(find.byTooltip('Wishlist'), findsOneWidget);
      if (route == '/home') expect(find.byTooltip('Cart'), findsOneWidget);
      expect(find.byTooltip('Profile'), findsNothing, reason: 'Profile lives in the drawer');
    });
  }
}

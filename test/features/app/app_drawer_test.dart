import 'package:customer_florex_app/features/app/presentation/widgets/drawer/app_drawer.dart';
import 'package:customer_florex_app/features/app/presentation/widgets/drawer/drawer_menu_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

/// The menu that replaced the Account tab: opened from the header, holding
/// every account screen, and leaving the customer where they were on Back.
void main() {
  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu').first);
    await AppHarness.settle(tester);
  }

  testWidgets('the header menu opens the drawer with the customer and every entry', (tester) async {
    await AppHarness.open(tester, '/home');

    await openMenu(tester);

    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('Priya Deshmukh'), findsWidgets);
    expect(find.text('asha@example.com'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppDrawer), matching: find.text('PD')),
      findsOneWidget,
      reason: 'initials stand in for a missing photo',
    );
    for (final entry in [
      'Current order',
      'Order history',
      'Profile',
      'Saved addresses',
      'Wishlist',
      'Notifications',
      'Help & support',
      'Sign out',
    ]) {
      expect(
        find.descendant(of: find.byType(AppDrawer), matching: find.text(entry)),
        findsOneWidget,
        reason: '$entry is missing from the drawer',
      );
    }
    // The owner removed the description line under every entry.
    for (final line in ['Photo, name and mobile number', 'Questions, answers and contact', 'Every order and its details']) {
      expect(find.text(line), findsNothing, reason: '"$line" should be gone');
    }
  });

  testWidgets('the drawer slides in from the end, where the menu button is', (tester) async {
    await AppHarness.open(tester, '/home');
    await openMenu(tester);

    final drawerLeft = tester.getTopLeft(find.byType(AppDrawer)).dx;
    expect(drawerLeft, greaterThan(0), reason: 'an end drawer starts right of the screen edge');
  });

  testWidgets('the last entry can be scrolled clear of the phone\'s navigation bar', (tester) async {
    const bar = 48.0;
    tester.view
      ..padding = const FakeViewPadding(bottom: bar)
      ..viewPadding = const FakeViewPadding(bottom: bar);
    await AppHarness.open(tester, '/home', height: 640);
    await openMenu(tester);

    final menu = find.descendant(of: find.byType(AppDrawer), matching: find.byType(ListView));
    await tester.drag(menu, const Offset(0, -2000));
    await AppHarness.settle(tester);

    final signOut = find.widgetWithText(DrawerMenuItem, 'Sign out');
    expect(tester.getBottomLeft(signOut).dy, lessThanOrEqualTo(640 - bar));
  });

  testWidgets('an entry closes the drawer, opens its screen, and Back returns', (tester) async {
    final app = await AppHarness.open(tester, '/home');
    await openMenu(tester);

    await tester.tap(find.text('Order history'));
    await AppHarness.settle(tester);

    expect(app.location, '/orders');
    expect(find.byType(AppDrawer), findsNothing);

    app.router.pop();
    await AppHarness.settle(tester);
    expect(app.location, '/home');
  });

  testWidgets('Profile in the drawer opens the profile screen', (tester) async {
    final app = await AppHarness.open(tester, '/home');
    await openMenu(tester);

    await tester.tap(find.text('Profile'));
    await AppHarness.settle(tester);

    expect(app.location, '/account/profile');
    expect(find.text('Personal details'), findsOneWidget);
  });

  testWidgets('a guest sees a sign-in invitation and no sign-out', (tester) async {
    final app = await AppHarness.open(tester, '/home', signedIn: false);
    await openMenu(tester);

    expect(find.text('Welcome to FLOREX'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);

    await tester.tap(find.text('SIGN IN'));
    await AppHarness.settle(tester);
    expect(app.location, '/sign-in');
  });

  testWidgets('a guest sees the whole welcome, store name from the server, on a 720px phone', (tester) async {
    await AppHarness.open(tester, '/home', signedIn: false);
    // 720 physical pixels at 2x: a 360dp-wide phone, as on the test device.
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(720, 1600);
    await AppHarness.settle(tester);
    await openMenu(tester);

    final title = tester.renderObject<RenderParagraph>(find.text('Welcome to FLOREX'));
    expect(title.didExceedMaxLines, isFalse, reason: 'the title must not be cut off');
  });

  testWidgets('signing out from the drawer asks first, then goes home as a guest', (tester) async {
    final app = await AppHarness.open(tester, '/cart');
    await openMenu(tester);

    await tester.tap(find.text('Sign out'));
    await AppHarness.settle(tester);
    expect(find.text('Sign out?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await AppHarness.settle(tester);

    expect(app.location, '/home');
    await openMenu(tester);
    expect(find.text('Welcome to FLOREX'), findsOneWidget);
  });

  testWidgets('a screen pushed over the tabs has a back button, not the menu', (tester) async {
    await AppHarness.open(tester, '/account/profile');

    expect(find.byTooltip('Menu'), findsNothing);
  });

  testWidgets('the old /account link lands on the profile', (tester) async {
    final app = await AppHarness.open(tester, '/account');

    expect(app.location, '/account/profile');
  });
}

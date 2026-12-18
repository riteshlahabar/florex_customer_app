import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/phone_frame.dart';
import '../router/app_routes.dart';
import 'app_nav_bar.dart';
import 'nav_tabs.dart';

/// Gives a screen pushed over the tabs the same bottom bar and phone frame the
/// tabs have, with [tab] shown as the one it belongs under.
///
/// Applied in `app_router.dart` rather than inside each screen: the screens
/// stay unaware of the bar, and a new route gets it by naming its tab in one
/// place instead of editing the screen.
///
/// Tapping a tab uses `go`, not `push`: the customer is already somewhere
/// inside the app, and the bar means "take me to that tab", not "stack another
/// copy of it on top of this".
class NavScaffold extends StatelessWidget {
  const NavScaffold({required this.tab, required this.child, super.key});

  /// The tab drawn active while this screen is on display; null for the
  /// drawer's screens (profile, addresses, help...), which belong to no tab.
  final NavTab? tab;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    /*
     | A screen reached with `go` rather than `push` (order placed, "My orders"
     | after it, a deep link) is the only page on the stack. System Back there
     | would close the app, so it goes Home instead; a pushed screen pops as
     | usual.
     */
    final isOnlyPage = ModalRoute.of(context)?.isFirst ?? false;

    return PopScope(
      canPop: !isOnlyPage,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.home);
      },
      child: _framed(context),
    );
  }

  Widget _framed(BuildContext context) {
    return PhoneFrame(
      child: Scaffold(
        /*
         | The child is a Scaffold of its own and is passed straight through.
         | This Scaffold already hands its body a MediaQuery with the bottom
         | padding removed (the bar sits in that space) and, because it resizes
         | for the keyboard itself, with the keyboard inset removed too.
         |
         | Do not re-wrap the child in MediaQuery.removePadding(context: ...)
         | with this build method's context: that MediaQuery sits above this
         | Scaffold and still carries the keyboard inset, so the inner Scaffold
         | would shrink for the keyboard a second time and leave a blank gap
         | from the keyboard up to the app bar.
         */
        body: child,
        bottomNavigationBar: AppNavBar(
          currentIndex: tab?.index ?? -1,
          onSelect: (index) => context.go(NavTab.values[index].route),
        ),
      ),
    );
  }
}

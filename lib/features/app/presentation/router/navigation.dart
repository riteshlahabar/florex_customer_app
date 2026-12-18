import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';

/// The five routes that are bottom-bar tabs rather than pushable screens.
const _tabRoots = <String>{Routes.home, Routes.shop, Routes.wishlist, Routes.cart, Routes.currentOrder};

/// Navigation that knows the difference between a tab and a screen.
///
/// A tab lives inside the shell's indexed stack, so going to one must switch
/// branches. Pushing it instead puts a second copy of the same page on the
/// root navigator, and the duplicate page key fails an assertion in
/// `Navigator` - which is exactly what "tap the cart icon" used to do.
extension FlorexNavigation on BuildContext {
  /// Switches to [location] when it is a tab, pushes it otherwise.
  void goTo(String location) => GoRouter.of(this).goTo(location);
}

/// The same for code that holds the router rather than a live context - the
/// drawer, which closes (and unmounts) before it navigates.
extension FlorexRouterNavigation on GoRouter {
  void goTo(String location) {
    final path = Uri.tryParse(location)?.path ?? location;
    if (_tabRoots.contains(path)) {
      go(location);
    } else {
      push(location);
    }
  }
}

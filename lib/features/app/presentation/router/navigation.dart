import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/domain/price_access.dart';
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

  /// Where a customer who may not see prices can do something about it: a
  /// guest signs in, anyone else sees the status of the account.
  void openPriceAccess(PriceAccess access) => goTo(access.status == null ? Routes.signIn : Routes.approval);
}

/// The same for code that holds the router rather than a live context - the
/// drawer, which closes (and unmounts) before it navigates.
extension FlorexRouterNavigation on GoRouter {
  void goTo(String location) {
    if (_tabRoots.contains(_pathOf(location))) {
      go(location);
    } else {
      push(location);
    }
  }

  /// The page under the one on screen, or null at the bottom of the stack.
  String? get locationBelow {
    final matches = routerDelegate.currentConfiguration.matches;
    return matches.length < 2 ? null : matches[matches.length - 2].matchedLocation;
  }

  /// Shows [location] in place of the current page - by going back when it is
  /// the page underneath, so the same page is never open twice.
  void replaceWith(String location) {
    if (!canPop() || _tabRoots.contains(_pathOf(location))) {
      go(location);
    } else if (locationBelow == _pathOf(location)) {
      pop();
    } else {
      pushReplacement(location);
    }
  }
}

String _pathOf(String location) => Uri.tryParse(location)?.path ?? location;

import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/florex_bottom_nav.dart';
import '../router/app_routes.dart';

/// The five bottom-bar tabs, in bar order.
///
/// One list, read by [TabShell] for the tabs themselves and by [NavScaffold]
/// for every screen pushed over them, so the bar cannot come out different on
/// the two. [index] is the bar position, which is also the shell branch index.
enum NavTab {
  home(icon: Icons.home_outlined, label: 'Home', route: Routes.home),
  shop(icon: Icons.grid_view_outlined, label: 'Shop', route: Routes.shop),
  wishlist(icon: Icons.favorite_border, label: 'Wishlist', route: Routes.wishlist),
  cart(icon: Icons.shopping_bag_outlined, label: 'Cart', route: Routes.cart),
  // "Current order" does not fit a 360px-wide phone's tab at a readable
  // size, so the bar says "My order"; the screen itself is titled Current order.
  currentOrder(icon: Icons.local_shipping_outlined, label: 'My order', route: Routes.currentOrder);

  const NavTab({required this.icon, required this.label, required this.route});

  final IconData icon;
  final String label;

  /// Where tapping this tab goes.
  final String route;

  /// The one tab that carries a count.
  static const counted = NavTab.cart;

  NavDestination destination({int? badge}) =>
      NavDestination(icon: icon, label: label, badge: badge);
}

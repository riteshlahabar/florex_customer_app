import 'app_routes.dart';

final _slug = RegExp(r'^[a-z0-9][a-z0-9-]{0,99}$');
final _orderNumber = RegExp(r'^[A-Za-z0-9-]{3,40}$');

/// Pages of the website that have no place in the app, so an address of one is
/// never read as the name of a CMS page.
const _websiteOnly = {
  'admin', 'api', 'build', 'checkout', 'delete-account', 'images', 'login', 'logout', 'payment', 'payments', 'register',
  'signup', 'storage', 'up', 'webhooks', //
};

/// The app's page for a path of the FLOREX website, or null when there is none.
///
/// The one map from website addresses to routes: admin-authored links, the
/// policy links and links opened from outside the app all go through it. Every
/// part is matched against a known shape before it reaches a route, only the
/// path counts, and nothing here can lead to checkout.
String? routeForStorePath(String path) {
  final parts = path.split('/').where((part) => part.isNotEmpty).toList(growable: false);
  if (parts.isEmpty) return Routes.home;

  final second = parts.length > 1 ? parts[1] : null;
  final slug = second != null && _slug.hasMatch(second) ? second : null;

  return switch (parts.first) {
    'home' => Routes.home,
    'product' || 'products' when slug != null => Routes.productOf(slug),
    'product' || 'products' || 'shop' => Routes.shop,
    'category' || 'categories' when slug != null => Routes.categoryOf(slug),
    'category' || 'categories' => Routes.categories,
    'search' => Routes.search,
    'offer' || 'offers' || 'collections' => Routes.offers,
    'page' || 'pages' when slug != null => Routes.pageOf(slug),
    'cart' => Routes.cart,
    'wishlist' => Routes.wishlist,
    'orders' => orderRoute(second),
    'order' when second != null => orderRoute(second),
    'account' => _account(second, parts.length > 2 ? parts[2] : null),
    'profile' => Routes.profile,
    'current-order' => Routes.currentOrder,
    'faq' || 'contact' => Routes.help,
    final name when parts.length == 1 && _slug.hasMatch(name) && !_websiteOnly.contains(name) => Routes.pageOf(name),
    _ => null,
  };
}

/// The order's own page when [number] looks like an order number. Whose order
/// it is, the server decides: another customer's answers "not found".
String orderRoute(Object? number) =>
    number is String && _orderNumber.hasMatch(number) ? Routes.orderOf(number) : Routes.orders;

String _account(String? section, String? id) => switch (section) {
  'orders' => orderRoute(id),
  'wishlist' => Routes.wishlist,
  'addresses' => Routes.addresses,
  'notifications' => Routes.notifications,
  _ => Routes.profile,
};

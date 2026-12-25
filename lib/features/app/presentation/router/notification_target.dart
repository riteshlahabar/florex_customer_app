import 'app_routes.dart';
import 'store_paths.dart';

/// The page a notification leads to, or null when it leads nowhere.
///
/// [action] is server data - `type` and, for an order, `order_number` - and is
/// the same whether the customer taps the row in the app or, once push is on,
/// the message on the phone. Only types this app knows are followed.
String? notificationTarget(Map<String, dynamic> action) => switch (action['type']) {
  'order' || 'orders' => orderRoute(action['order_number']),
  'wishlist' => Routes.wishlist,
  'cart' => Routes.cart,
  'account' => Routes.approval,
  'shop' || 'products' => Routes.shop,
  _ => null,
};

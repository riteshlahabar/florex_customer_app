import '../../../catalog/domain/content_report.dart';

/// Every route path and name in one place, so no screen builds a URL by hand.
///
/// Paths are deep-linkable: a product is `/product/<slug>`, an order is
/// `/orders/<number>`. Path segments built from input are validated by the
/// repositories before they reach a URL, as the security rules require.
abstract final class Routes {
  // Entry and auth.
  static const splash = '/';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const signInHelp = '/sign-in/help';

  // The five bottom-bar tabs.
  static const home = '/home';
  static const shop = '/shop';
  static const wishlist = '/wishlist';
  static const cart = '/cart';
  static const currentOrder = '/current-order';

  /// The old Account tab. Kept as a path so an old link still lands, on the
  /// profile (see the redirect in app_router.dart).
  static const account = '/account';

  // Catalog.
  static const categories = '/categories';
  static const search = '/search';
  static const offers = '/offers';

  /// `/product/:slug`
  static const product = '/product';
  static String productOf(String slug) => '$product/$slug';

  /// `/review/:slug?name=<product name>`: the review form for one product.
  static const review = '/review';
  static String reviewOf(String slug, {String? productName}) => Uri(
        path: '$review/${Uri.encodeComponent(slug)}',
        queryParameters: productName == null ? null : {'name': productName},
      ).toString();

  /// `/question/:slug?name=<product name>`: asking about one product.
  static const question = '/question';
  static String questionOf(String slug, {String? productName}) => Uri(
        path: '$question/${Uri.encodeComponent(slug)}',
        queryParameters: productName == null ? null : {'name': productName},
      ).toString();

  /// `/report/:slug/:target/:id`: reporting a review, a question or an answer.
  static const report = '/report';
  static String reportOf(ReportedContent content) =>
      '$report/${Uri.encodeComponent(content.productSlug)}/${content.target.name}/${content.id}';

  /// `/category/:slug`: one category's flowers, pushed over the screen it
  /// was tapped on so Back returns there.
  static const category = '/category';
  static String categoryOf(String slug) => '$category/$slug';

  // Checkout.
  static const checkout = '/checkout';
  static const checkoutAddress = '/checkout/address';
  static const checkoutAddressNew = '/checkout/address/new';
  static String checkoutAddressEdit(int id) => '/checkout/address/$id';
  static const checkoutSchedule = '/checkout/schedule';
  static const checkoutPayment = '/checkout/payment';

  /// `/order-placed/:number`
  static const orderPlaced = '/order-placed';
  static String orderPlacedOf(String number) => '$orderPlaced/$number';

  // Orders.
  static const orders = '/orders';
  static String orderOf(String number) => '$orders/$number';

  // Profile and the drawer's screens (paths kept under /account for old links).
  static const profile = '/account/profile';

  /// Whether FLOREX has approved the account, and what to do if not.
  static const approval = '/account/approval';
  static const deleteAccount = '/account/delete';
  static const addresses = '/account/addresses';
  static const addressNew = '/account/addresses/new';
  static String addressEdit(int id) => '/account/addresses/$id';
  static const notifications = '/account/notifications';
  static const help = '/account/help';

  /// `/page/:slug` for a CMS page (terms, privacy, about).
  static const page = '/page';
  static String pageOf(String slug) => '$page/$slug';
}

/// Named routes, used where a name reads better than a path.
abstract final class RouteNames {
  static const splash = 'splash';
  static const welcome = 'welcome';
  static const signIn = 'signIn';
  static const signUp = 'signUp';
  static const signInHelp = 'signInHelp';
  static const home = 'home';
  static const shop = 'shop';
  static const wishlist = 'wishlist';
  static const cart = 'cart';
  static const currentOrder = 'currentOrder';
  static const categories = 'categories';
  static const search = 'search';
  static const offers = 'offers';
  static const category = 'category';
  static const product = 'product';
  static const review = 'review';
  static const question = 'question';
  static const report = 'report';
  static const checkout = 'checkout';
  static const checkoutAddress = 'checkoutAddress';
  static const checkoutAddressForm = 'checkoutAddressForm';
  static const checkoutSchedule = 'checkoutSchedule';
  static const checkoutPayment = 'checkoutPayment';
  static const orderPlaced = 'orderPlaced';
  static const orders = 'orders';
  static const orderDetails = 'orderDetails';
  static const profile = 'profile';
  static const approval = 'approval';
  static const deleteAccount = 'deleteAccount';
  static const addresses = 'addresses';
  static const addressForm = 'addressForm';
  static const notifications = 'notifications';
  static const help = 'help';
  static const page = 'contentPage';
}

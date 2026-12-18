import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../addresses/presentation/screens/address_book_screen.dart';
import '../../../addresses/presentation/screens/address_form_screen.dart';
import '../../../addresses/presentation/screens/address_selection_screen.dart';
import '../../../auth/presentation/screens/profile_screen.dart';
import '../../../auth/presentation/session_view_model.dart';
import '../../../cart/presentation/screens/cart_screen.dart';
import '../../../catalog/presentation/screens/categories_screen.dart';
import '../../../catalog/presentation/screens/offers_screen.dart';
import '../../../catalog/presentation/screens/product_details_screen.dart';
import '../../../catalog/presentation/screens/product_listing_screen.dart';
import '../../../catalog/presentation/screens/review_form_screen.dart';
import '../../../catalog/presentation/screens/search_screen.dart';
import '../../../content/presentation/screens/content_page_screen.dart';
import '../../../content/presentation/screens/home_screen.dart';
import '../../../delivery/presentation/screens/delivery_schedule_screen.dart';
import '../../../notifications/presentation/screens/notifications_help_screen.dart';
import '../../../orders/presentation/screens/checkout_screen.dart';
import '../../../orders/presentation/screens/current_order_screen.dart';
import '../../../orders/presentation/screens/order_details_screen.dart';
import '../../../orders/presentation/screens/order_placed_screen.dart';
import '../../../orders/presentation/screens/orders_screen.dart';
import '../../../wishlist/presentation/screens/wishlist_screen.dart';
import '../widgets/nav_scaffold.dart';
import '../widgets/nav_tabs.dart';
import '../widgets/tab_shell.dart';
import 'app_routes.dart';
import 'auth_routes.dart';
import 'guarded_routes.dart';

/// The app's single router.
///
/// Five bottom-bar tabs live in a [StatefulShellRoute] so each keeps its own
/// navigation stack. Everything pushed over them is wrapped in a [NavScaffold]
/// naming the tab it belongs under, so the bottom bar is on every screen and
/// shows where the customer is - a product keeps Shop lit, an order keeps
/// Current order lit, and the drawer's screens (profile, addresses, help)
/// light none. The auth screens are deliberately outside it: there is no tab
/// to go to before signing in.
///
/// This is the only place that knows about every feature's screens: the `app`
/// feature is the composition root for navigation, the way
/// `core/di/core_providers.dart` is for core objects.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _SessionRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) =>
        guestRedirect(location: state.matchedLocation, isSignedIn: ref.read(isSignedInProvider)),
    routes: [
      GoRoute(path: Routes.splash, redirect: (_, _) => Routes.home),
      ...authRoutes,
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => TabShell(shell: shell),
        branches: [
          _branch(path: Routes.home, name: RouteNames.home, builder: (_, _) => const HomeScreen()),
          _branch(
            path: Routes.shop,
            name: RouteNames.shop,
            builder: (_, state) => ProductListingScreen(categorySlug: state.uri.queryParameters['category']),
          ),
          _branch(path: Routes.wishlist, name: RouteNames.wishlist, builder: (_, _) => const WishlistScreen()),
          _branch(path: Routes.cart, name: RouteNames.cart, builder: (_, _) => const CartScreen()),
          _branch(
            path: Routes.currentOrder,
            name: RouteNames.currentOrder,
            builder: (_, _) => const CurrentOrderScreen(),
          ),
        ],
      ),

      // Catalog, pushed over the tabs.
      GoRoute(
        path: Routes.categories,
        name: RouteNames.categories,
        builder: (_, _) => const NavScaffold(tab: NavTab.shop, child: CategoriesScreen()),
      ),
      GoRoute(
        path: Routes.search,
        name: RouteNames.search,
        builder: (_, _) => const NavScaffold(tab: NavTab.shop, child: SearchScreen()),
      ),
      GoRoute(
        path: Routes.offers,
        name: RouteNames.offers,
        builder: (_, _) => const NavScaffold(tab: NavTab.shop, child: OffersScreen()),
      ),
      GoRoute(
        path: '${Routes.category}/:slug',
        name: RouteNames.category,
        builder: (_, state) => NavScaffold(
          tab: NavTab.shop,
          child: ProductListingScreen(categorySlug: state.pathParameters['slug']),
        ),
      ),
      GoRoute(
        path: '${Routes.product}/:slug',
        name: RouteNames.product,
        builder: (_, state) => NavScaffold(
          tab: NavTab.shop,
          child: ProductDetailsScreen(slug: state.pathParameters['slug']!),
        ),
      ),
      GoRoute(
        path: '${Routes.review}/:slug',
        name: RouteNames.review,
        builder: (_, state) => NavScaffold(
          tab: NavTab.shop,
          child: ReviewFormScreen(
            productSlug: state.pathParameters['slug']!,
            productName: state.uri.queryParameters['name'],
          ),
        ),
      ),

      // Checkout.
      GoRoute(
        path: Routes.checkoutAddress,
        name: RouteNames.checkoutAddress,
        builder: (_, _) => const NavScaffold(tab: NavTab.cart, child: AddressSelectionScreen()),
        routes: [
          GoRoute(
            path: 'new',
            name: RouteNames.checkoutAddressForm,
            builder: (_, _) => const NavScaffold(tab: NavTab.cart, child: AddressFormScreen()),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => NavScaffold(
              tab: NavTab.cart,
              child: AddressFormScreen(addressId: int.tryParse(state.pathParameters['id'] ?? '')),
            ),
          ),
        ],
      ),
      GoRoute(
        path: Routes.checkoutSchedule,
        name: RouteNames.checkoutSchedule,
        builder: (_, _) => const NavScaffold(tab: NavTab.cart, child: DeliveryScheduleScreen()),
      ),
      GoRoute(
        path: Routes.checkoutPayment,
        name: RouteNames.checkoutPayment,
        builder: (_, _) => const NavScaffold(tab: NavTab.cart, child: CheckoutScreen()),
      ),
      GoRoute(
        path: '${Routes.orderPlaced}/:number',
        name: RouteNames.orderPlaced,
        builder: (_, state) => NavScaffold(
          tab: NavTab.cart,
          child: OrderPlacedScreen(orderNumber: state.pathParameters['number']!),
        ),
      ),

      // Orders.
      GoRoute(
        path: Routes.orders,
        name: RouteNames.orders,
        builder: (_, _) => const NavScaffold(tab: NavTab.currentOrder, child: OrdersScreen()),
        routes: [
          GoRoute(
            path: ':number',
            name: RouteNames.orderDetails,
            builder: (_, state) => NavScaffold(
              tab: NavTab.currentOrder,
              child: OrderDetailsScreen(orderNumber: state.pathParameters['number']!),
            ),
          ),
        ],
      ),

      // Profile and the drawer's screens: no tab is theirs, so none is lit.
      GoRoute(path: Routes.account, redirect: (_, _) => Routes.profile),
      GoRoute(
        path: Routes.profile,
        name: RouteNames.profile,
        builder: (_, _) => const NavScaffold(tab: null, child: ProfileScreen()),
      ),
      GoRoute(
        path: Routes.addresses,
        name: RouteNames.addresses,
        builder: (_, _) => const NavScaffold(tab: null, child: AddressBookScreen()),
        routes: [
          GoRoute(
            path: 'new',
            name: RouteNames.addressForm,
            builder: (_, _) => const NavScaffold(tab: null, child: AddressFormScreen()),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => NavScaffold(
              tab: null,
              child: AddressFormScreen(addressId: int.tryParse(state.pathParameters['id'] ?? '')),
            ),
          ),
        ],
      ),
      GoRoute(
        path: Routes.notifications,
        name: RouteNames.notifications,
        builder: (_, _) => const NavScaffold(tab: null, child: NotificationsHelpScreen()),
      ),
      GoRoute(
        path: Routes.help,
        name: RouteNames.help,
        builder: (_, _) => const NavScaffold(tab: null, child: NotificationsHelpScreen(initialTab: 1)),
      ),
      GoRoute(
        path: '${Routes.page}/:slug',
        name: RouteNames.page,
        builder: (_, state) => NavScaffold(
          tab: null,
          child: ContentPageScreen(slug: state.pathParameters['slug']!),
        ),
      ),
    ],
    errorBuilder: (context, state) => _RouteNotFound(location: state.uri.toString()),
  );
});

StatefulShellBranch _branch({
  required String path,
  required String name,
  required Widget Function(BuildContext, GoRouterState) builder,
}) => StatefulShellBranch(
  routes: [GoRoute(path: path, name: name, builder: builder)],
);

/// Re-runs [GoRouter.redirect] when the customer signs in or out, so a
/// protected screen cannot be left on display after a sign-out.
class _SessionRefresh extends ChangeNotifier {
  _SessionRefresh(Ref ref) {
    _subscription = ref.listen(isSignedInProvider, (_, _) => notifyListeners(), fireImmediately: false);
  }

  late final ProviderSubscription<bool> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

class _RouteNotFound extends StatelessWidget {
  const _RouteNotFound({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.local_florist_outlined, size: 34),
            const SizedBox(height: 12),
            const Text('That page could not be found.'),
            const SizedBox(height: 6),
            Text(location, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(onPressed: () => context.go(Routes.home), child: const Text('GO HOME')),
          ],
        ),
      ),
    ),
  );
}

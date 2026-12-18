import 'app_routes.dart';

/// The screens that cannot work without a session, because the API they read
/// is scoped to a customer.
///
/// Browsing, the cart and the account landing screen are deliberately not
/// here: a guest can shop, and the wishlist, notifications and account
/// screens show their own "sign in" panel rather than being redirected away
/// from, which keeps the customer where they were.
const _protectedPrefixes = <String>[
  Routes.checkout,
  Routes.orders,
  Routes.orderPlaced,
  Routes.profile,
  Routes.addresses,
  Routes.review,
];

/// Sends a guest to sign-in when they reach a protected route, and nowhere
/// otherwise. Returning null means "let this navigation happen".
String? guestRedirect({required String location, required bool isSignedIn}) {
  if (isSignedIn) return null;

  final isProtected = _protectedPrefixes.any((prefix) => location == prefix || location.startsWith('$prefix/'));
  return isProtected ? Routes.signIn : null;
}

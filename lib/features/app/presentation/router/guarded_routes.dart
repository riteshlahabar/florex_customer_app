import '../../../auth/domain/price_access.dart';
import 'app_routes.dart';

/// The screens that cannot work without a session, because the API they read
/// is scoped to a customer.
///
/// Browsing is deliberately not here, and the cart, wishlist and notifications
/// show their own "sign in" panel rather than being redirected away from,
/// which keeps the customer where they were.
const _protectedPrefixes = <String>[
  Routes.checkout,
  Routes.orders,
  Routes.orderPlaced,
  Routes.profile,
  Routes.approval,
  Routes.deleteAccount,
  Routes.addresses,
  Routes.review,
  Routes.question,
  Routes.report,
];

/// Whether [uri] is one of the app pages that need a session.
bool isProtected(Uri uri) => _isUnderAny(uri.path, _protectedPrefixes);

/// The query parameter that carries the page to open after signing in.
const returnToParameter = 'from';

/// Sends a guest who reaches a protected route to sign-in, remembering the
/// page, and a customer who may not buy yet from checkout to the account
/// status. Returning null means "let this navigation happen".
String? accessRedirect({required Uri uri, required PriceAccess access}) {
  if (access.status == null) {
    return isProtected(uri) ? signInLocation(returnTo: uri.toString()) : null;
  }
  return !access.isOpen && _isUnder(uri.path, Routes.checkout) ? Routes.approval : null;
}

/// Sign-in or sign-up, going on to [returnTo] afterwards.
String signInLocation({bool signUp = false, String? returnTo}) => Uri(
      path: signUp ? Routes.signUp : Routes.signIn,
      queryParameters: returnTo == null ? null : {returnToParameter: returnTo},
    ).toString();

/// The splash screen, going on to [uri] once the saved session has been read.
String openingLocation(Uri uri) =>
    Uri(path: Routes.splash, queryParameters: {returnToParameter: uri.toString()}).toString();

/// The page to open after signing in, as [uri] names it. Only one of the
/// app's own protected pages: a link must not choose any other destination.
String? returnToOf(Uri uri) {
  final target = uri.queryParameters[returnToParameter];
  final parsed = target == null ? null : Uri.tryParse(target);
  if (parsed == null || parsed.hasScheme || parsed.hasAuthority) return null;
  return isProtected(parsed) ? target : null;
}

bool _isUnderAny(String path, Iterable<String> prefixes) => prefixes.any((prefix) => _isUnder(path, prefix));

bool _isUnder(String path, String prefix) => path == prefix || path.startsWith('$prefix/');

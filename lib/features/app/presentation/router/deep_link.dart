import 'app_routes.dart';
import 'store_paths.dart';

/// Whether [uri] came from outside the app (a link tapped in a browser, a
/// message or an email). The app's own locations never name a host.
bool isExternalLink(Uri uri) => uri.hasScheme || uri.hasAuthority;

/// The app's page for a [link] from outside, which anyone can write.
///
/// Only an https link to the store's own [host] is followed, and only its path
/// is read: a query string or a fragment - a token, a code, a page to go on to -
/// is dropped. Anything else opens Home. The route it answers then passes the
/// same guards as every other, so an order still asks a guest to sign in.
String deepLinkLocation(Uri link, {required String host}) {
  final isStore = link.scheme == 'https' && link.host == host.toLowerCase() && link.userInfo.isEmpty && !link.hasPort;
  return (isStore ? routeForStorePath(link.path) : null) ?? Routes.home;
}

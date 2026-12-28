import '../../../auth/domain/price_access.dart';
import 'app_routes.dart';
import 'deep_link.dart';
import 'guarded_routes.dart';

/// Where a navigation to [uri] really goes; null lets it happen.
///
/// A link from outside becomes one of the app's pages first. A page that needs
/// a session waits on the splash screen while the saved one is still being
/// read, so an order link does not ask a signed-in customer to sign in.
String? appRedirect({required Uri uri, required PriceAccess access, required String linkHost}) {
  if (isExternalLink(uri)) return deepLinkLocation(uri, host: linkHost);

  if (uri.path == Routes.splash) {
    final next = returnToOf(uri);
    if (next == null) return Routes.home;
    return access.isChecking ? null : next;
  }
  if (access.isChecking && isProtected(uri)) return openingLocation(uri);
  return accessRedirect(uri: uri, access: access);
}

const _storeHosts = {'play.google.com', 'apps.apple.com'};

/// The app's page in the phone's store, from the address the server sent; null
/// unless it is an https page of Google Play or the App Store, so a wrong
/// setting can never send a customer somewhere else to "update".
Uri? storeLinkOf(String? url) {
  final link = url == null ? null : Uri.tryParse(url.trim());
  if (link == null || link.scheme != 'https' || link.userInfo.isNotEmpty) return null;
  return _storeHosts.contains(link.host) ? link : null;
}

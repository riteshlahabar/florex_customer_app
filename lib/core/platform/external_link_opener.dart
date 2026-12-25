import 'package:flutter/services.dart';

/// Opens an address outside the app.
abstract interface class ExternalLinkOpener {
  /// False when the phone could not open it.
  Future<bool> open(Uri link);
}

/// Hands the address to the phone: `ACTION_VIEW` on Android, `UIApplication`
/// on iOS (see `MainActivity.kt` and `AppDelegate.swift`). Both ends refuse
/// anything but https.
class PlatformLinkOpener implements ExternalLinkOpener {
  const PlatformLinkOpener();

  static const _channel = MethodChannel('com.florex.customer/external_link');

  @override
  Future<bool> open(Uri link) async {
    if (link.scheme != 'https') return false;
    try {
      return await _channel.invokeMethod<bool>('open', link.toString()) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

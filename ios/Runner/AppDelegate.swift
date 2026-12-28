import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // The iOS side of PlatformLinkOpener (external_link_opener.dart).
    FlutterMethodChannel(
      name: "com.florex.customer/external_link",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "open", let link = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let url = URL(string: link), url.scheme == "https" else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { isOpen in result(isOpen) }
    }
  }
}

import 'package:flutter/foundation.dart';

/// Build-time configuration, read from `--dart-define` values.
///
/// Nothing secret lives here: the app holds no API keys. The base URL differs
/// per flavour (local, staging, production) and is passed at build time:
///
/// ```
/// flutter run --dart-define=FLOREX_API_BASE_URL=http://10.0.2.2:8000/api/v1
/// ```
@immutable
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.appVersion,
    required this.platform,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 20),
  });

  /// Reads the defines and enforces HTTPS outside debug builds, so a release
  /// build can never send a token over plain HTTP.
  factory AppConfig.fromEnvironment({required String platform}) {
    const baseUrl = String.fromEnvironment(
      'FLOREX_API_BASE_URL',
      defaultValue: 'https://florex.turnkeyinfotech.live/api/v1',
    );
    const version = String.fromEnvironment('FLOREX_APP_VERSION', defaultValue: '1.0.0');

    assertSecureBaseUrl(baseUrl, isDebug: kDebugMode);

    return AppConfig(apiBaseUrl: baseUrl, appVersion: version, platform: platform);
  }

  final String apiBaseUrl;
  final String appVersion;

  /// The website whose links open in the app: the one the API is part of. The
  /// Android and iOS projects name it too (see ARCHITECTURE.md -> Navigation).
  String get linkHost => Uri.parse(apiBaseUrl).host;

  /// `android` or `ios` - the values `/devices` and `/app/version` use.
  final String platform;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  /// Throws when a non-debug build points at anything but HTTPS.
  static void assertSecureBaseUrl(String url, {required bool isDebug}) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      throw StateError('FLOREX_API_BASE_URL is not a valid URL.');
    }
    if (!isDebug && uri.scheme != 'https') {
      throw StateError('Release builds must use an https:// API base URL.');
    }
  }
}

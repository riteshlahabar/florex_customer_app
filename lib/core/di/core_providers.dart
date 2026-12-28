import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/approval_signal.dart';
import '../network/dio_api_client.dart';
import '../network/file_upload_client.dart';
import '../network/interceptors/app_headers_interceptor.dart';
import '../network/interceptors/approval_interceptor.dart';
import '../network/interceptors/auth_interceptor.dart';
import '../network/interceptors/cart_token_interceptor.dart';
import '../network/interceptors/refresh_interceptor.dart';
import '../network/interceptors/safe_log_interceptor.dart';
import '../network/session_expiry.dart';
import '../network/token_refresher.dart';
import '../platform/external_link_opener.dart';
import '../storage/cart_token_store.dart';
import '../storage/flutter_secure_store.dart';
import '../storage/intro_store.dart';
import '../storage/secure_store.dart';
import '../storage/session_store.dart';

/// Composition root for the core layer. Every concrete class is chosen here;
/// everything else depends on the interfaces. Tests override these providers.

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(
    platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
  ),
);

final secureStoreProvider = Provider<SecureStore>((ref) => FlutterSecureStore());

final sessionStoreProvider = Provider<SessionStore>((ref) => SecureSessionStore(ref.watch(secureStoreProvider)));

final cartTokenStoreProvider = Provider<CartTokenStore>((ref) => SecureCartTokenStore(ref.watch(secureStoreProvider)));

final introStoreProvider = Provider<IntroStore>((ref) => SecureIntroStore(ref.watch(secureStoreProvider)));

final externalLinkOpenerProvider = Provider<ExternalLinkOpener>((ref) => const PlatformLinkOpener());

final sessionExpiryProvider = Provider<SessionExpirySignal>((ref) {
  final signal = SessionExpirySignal();
  ref.onDispose(signal.dispose);
  return signal;
});

final approvalRequiredSignalProvider = Provider<ApprovalRequiredSignal>((ref) {
  final signal = ApprovalRequiredSignal();
  ref.onDispose(signal.dispose);
  return signal;
});

BaseOptions _options(AppConfig config) => BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      responseType: ResponseType.json,
    );

/// Refreshes on its own Dio without the refresh interceptor, so a failed
/// refresh cannot recurse.
final tokenRefresherProvider = Provider<TokenRefresher>((ref) {
  final bare = Dio(_options(ref.watch(appConfigProvider)));
  ref.onDispose(bare.close);
  return ApiTokenRefresher(bareDio: bare, sessions: ref.watch(sessionStoreProvider));
});

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final sessions = ref.watch(sessionStoreProvider);
  final dio = Dio(_options(config));
  final refresher = ref.watch(tokenRefresherProvider);

  dio.interceptors.addAll([
    AppHeadersInterceptor(appVersion: config.appVersion, platform: config.platform),
    AuthInterceptor(sessions),
    CartTokenInterceptor(ref.watch(cartTokenStoreProvider)),
    // Before the refresh, so a replayed call is not reported twice.
    ApprovalInterceptor(ref.watch(approvalRequiredSignalProvider)),
    RefreshInterceptor(dio: dio, refresher: refresher, sessions: sessions, expiry: ref.watch(sessionExpiryProvider)),
    if (kDebugMode) SafeLogInterceptor(),
  ]);
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => DioApiClient(ref.watch(dioProvider)));

/// Multipart uploads (the profile photo) over the same Dio, so they carry the
/// same headers, token and refresh as every other call.
final fileUploadClientProvider = Provider<FileUploadClient>((ref) => DioApiClient(ref.watch(dioProvider)));

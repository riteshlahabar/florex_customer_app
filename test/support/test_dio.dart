import 'package:customer_florex_app/core/network/approval_signal.dart';
import 'package:customer_florex_app/core/network/interceptors/app_headers_interceptor.dart';
import 'package:customer_florex_app/core/network/interceptors/approval_interceptor.dart';
import 'package:customer_florex_app/core/network/interceptors/auth_interceptor.dart';
import 'package:customer_florex_app/core/network/interceptors/cart_token_interceptor.dart';
import 'package:customer_florex_app/core/network/interceptors/refresh_interceptor.dart';
import 'package:customer_florex_app/core/network/session_expiry.dart';
import 'package:customer_florex_app/core/network/token_refresher.dart';
import 'package:customer_florex_app/core/storage/cart_token_store.dart';
import 'package:customer_florex_app/core/storage/secure_store.dart';
import 'package:customer_florex_app/core/storage/session_store.dart';
import 'package:dio/dio.dart';

import 'fake_adapter.dart';

/// The production interceptor chain over a [FakeAdapter].
class TestHttp {
  TestHttp(Map<String, FakeHandler> routes, {TokenRefresher Function(SessionStore sessions)? refresher})
      : adapter = FakeAdapter(routes),
        store = InMemorySecureStore() {
    sessions = SecureSessionStore(store);
    cartTokens = SecureCartTokenStore(store);
    dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))..httpClientAdapter = adapter;
    final bare = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))..httpClientAdapter = adapter;
    dio.interceptors.addAll([
      AppHeadersInterceptor(appVersion: '1.0.0', platform: 'android'),
      AuthInterceptor(sessions),
      CartTokenInterceptor(cartTokens),
      ApprovalInterceptor(approval),
      RefreshInterceptor(
        dio: dio,
        refresher: refresher?.call(sessions) ?? ApiTokenRefresher(bareDio: bare, sessions: sessions),
        sessions: sessions,
        expiry: expiry,
      ),
    ]);
  }

  final FakeAdapter adapter;
  final InMemorySecureStore store;
  final ApprovalRequiredSignal approval = ApprovalRequiredSignal();
  final SessionExpirySignal expiry = SessionExpirySignal();
  late final SessionStore sessions;
  late final CartTokenStore cartTokens;
  late final Dio dio;
}

import 'package:dio/dio.dart';

/// Adds the headers every call carries: JSON, and the app version and
/// platform (for the backend's version gate and diagnostics).
class AppHeadersInterceptor extends Interceptor {
  AppHeadersInterceptor({required this.appVersion, required this.platform});

  final String appVersion;
  final String platform;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept'] = 'application/json';
    options.headers['X-App-Version'] = appVersion;
    options.headers['X-App-Platform'] = platform;
    handler.next(options);
  }
}

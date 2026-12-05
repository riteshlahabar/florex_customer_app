import 'package:dio/dio.dart';

import '../../storage/cart_token_store.dart';

/// Carries the guest cart token: sends `X-Cart-Token` on cart calls and saves
/// a newly issued one from the response header.
class CartTokenInterceptor extends Interceptor {
  CartTokenInterceptor(this._tokens);

  static const header = 'X-Cart-Token';

  final CartTokenStore _tokens;

  static bool _isCartCall(RequestOptions options) => options.path.startsWith('/cart');

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (_isCartCall(options)) {
      final token = await _tokens.read();
      if (token != null && token.isNotEmpty) options.headers[header] = token;
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) async {
    final issued = response.headers.value(header);
    // The server issues 40 random alphanumerics; anything else is not stored.
    if (issued != null && RegExp(r'^[A-Za-z0-9]{40}$').hasMatch(issued)) {
      await _tokens.save(issued);
    }
    handler.next(response);
  }
}

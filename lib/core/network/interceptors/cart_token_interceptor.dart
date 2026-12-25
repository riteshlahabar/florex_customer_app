import 'package:dio/dio.dart';

import '../../storage/cart_token_store.dart';

/// Names the cart an older app version built for a guest, on the one call that
/// needs it: `POST /cart/merge`. No other call carries the token.
class CartTokenInterceptor extends Interceptor {
  CartTokenInterceptor(this._tokens);

  static const header = 'X-Cart-Token';
  static const mergePath = '/cart/merge';

  final CartTokenStore _tokens;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.path == mergePath) {
      final token = await _tokens.read();
      if (token != null && token.isNotEmpty) options.headers[header] = token;
    }
    handler.next(options);
  }
}

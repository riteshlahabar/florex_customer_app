import '../../../core/network/api_client.dart';
import '../../../core/storage/cart_token_store.dart';
import '../domain/cart.dart';
import '../domain/cart_repository.dart';

/// The token of an older app's guest cart travels in `X-Cart-Token`, on the
/// merge only (CartTokenInterceptor), so this class only shapes requests and
/// parses carts.
class CartRepositoryImpl implements CartRepository, CartMerger {
  CartRepositoryImpl(this._api, this._tokens);

  final ApiClient _api;
  final CartTokenStore _tokens;

  static const _maxQuantity = 99;

  @override
  Future<Cart> get({String? pincode}) async =>
      Cart.fromJson((await _api.get('/cart', query: {'pincode': ?pincode})).object);

  @override
  Future<Cart> add(int variantId, {int quantity = 1}) async => Cart.fromJson(
        (await _api.post('/cart/items', body: {'variant_id': variantId, 'quantity': _clamp(quantity)})).object,
      );

  @override
  Future<Cart> updateQuantity(int lineId, int quantity) async =>
      Cart.fromJson((await _api.patch('/cart/items/$lineId', body: {'quantity': _clamp(quantity)})).object);

  @override
  Future<Cart> remove(int lineId) async => Cart.fromJson((await _api.delete('/cart/items/$lineId')).object);

  @override
  Future<Cart> clear() async => Cart.fromJson((await _api.delete('/cart')).object);

  @override
  Future<Cart> applyCoupon(String code) async =>
      Cart.fromJson((await _api.post('/cart/coupon', body: {'code': code.trim().toUpperCase()})).object);

  @override
  Future<Cart> removeCoupon() async => Cart.fromJson((await _api.delete('/cart/coupon')).object);

  @override
  Future<void> mergeGuestCart() async {
    final token = await _tokens.read();
    if (token == null) return;
    await _api.post('/cart/merge');
    // The guest cart no longer exists; a stale token must not be sent again.
    await _tokens.clear();
  }

  int _clamp(int quantity) => quantity.clamp(1, _maxQuantity);
}

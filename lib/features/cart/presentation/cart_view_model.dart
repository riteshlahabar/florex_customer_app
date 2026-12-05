import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import '../domain/cart.dart';
import '../domain/cart_repository.dart';
import 'cart_providers.dart';

/// The cart screen and the cart badge. Every mutation returns the server's
/// whole cart, so the state is always exactly what the server holds.
/// Actions return a [Failure] (or null) instead of replacing the cart with
/// an error, so a refused coupon does not blank the screen.
class CartViewModel extends AsyncNotifier<Cart> {
  String? _pincode;

  CartRepository get _repo => ref.read(cartRepositoryProvider);

  @override
  Future<Cart> build() => ref.watch(cartRepositoryProvider).get(pincode: _pincode);

  /// Includes the delivery charge for [pincode] in the totals preview.
  Future<Failure?> previewDeliveryTo(String? pincode) {
    _pincode = pincode;
    return _apply(() => _repo.get(pincode: pincode));
  }

  Future<Failure?> add(int variantId, {int quantity = 1}) => _apply(() => _repo.add(variantId, quantity: quantity));

  Future<Failure?> setQuantity(int lineId, int quantity) =>
      quantity < 1 ? remove(lineId) : _apply(() => _repo.updateQuantity(lineId, quantity));

  Future<Failure?> remove(int lineId) => _apply(() => _repo.remove(lineId));

  Future<Failure?> clear() => _apply(_repo.clear);

  Future<Failure?> applyCoupon(String code) => _apply(() => _repo.applyCoupon(code));

  Future<Failure?> removeCoupon() => _apply(_repo.removeCoupon);

  Future<Failure?> _apply(Future<Cart> Function() action) => runMutation(() async {
        final cart = await action();
        if (ref.mounted) state = AsyncData(cart);
      });
}

final cartViewModelProvider = AsyncNotifierProvider<CartViewModel, Cart>(CartViewModel.new);

/// The header badge: number of items, 0 while loading or on error.
final cartCountProvider = Provider<int>((ref) => ref.watch(cartViewModelProvider).value?.totals.itemCount ?? 0);

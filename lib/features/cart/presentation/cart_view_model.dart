import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_code.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/async_value_x.dart';
import '../../../core/presentation/mutation.dart';
import '../../auth/presentation/price_access_providers.dart';
import '../domain/cart.dart';
import '../domain/cart_repository.dart';
import 'cart_providers.dart';

/// The cart screen and the cart badge. Only an approved customer has a cart;
/// anyone else holds an empty one and nothing is asked of the server. Every
/// mutation returns the server's whole cart, so the state is always exactly
/// what the server holds.
/// Actions return a [Failure] (or null) instead of replacing the cart with
/// an error, so a refused coupon does not blank the screen.
class CartViewModel extends AsyncNotifier<Cart> {
  String? _pincode;

  CartRepository get _repo => ref.read(cartRepositoryProvider);

  @override
  Future<Cart> build() async {
    final repository = ref.watch(cartRepositoryProvider);
    final merger = ref.watch(cartMergerProvider);
    await ref.watchPriceScope();
    if (!ref.read(priceAccessProvider).isOpen) return const Cart.empty();

    // Quiet when it fails: the token is kept, and the next load tries again.
    await runMutation(merger.mergeGuestCart);
    return repository.get(pincode: _pincode);
  }

  /// Includes the delivery charge for [pincode] in the totals preview.
  Future<Failure?> previewDeliveryTo(String? pincode) {
    _pincode = pincode;
    return _apply(() => _repo.get(pincode: pincode));
  }

  Future<Failure?> add(int variantId, {required int quantity}) => _apply(() => _repo.add(variantId, quantity: quantity));

  Future<Failure?> setQuantity(int lineId, int quantity) async {
    if (quantity < 1) return remove(lineId);
    final failure = await _apply(() => _repo.updateQuantity(lineId, quantity));
    if (failure case BusinessRuleFailure(code: ErrorCode.quantityNotAllowed)) {
      // The minimum or the step changed since the cart was read; without the
      // new ones the next step would be refused too.
      if (ref.mounted) await _apply(() => _repo.get(pincode: _pincode));
    }
    return failure;
  }

  Future<Failure?> remove(int lineId) => _apply(() => _repo.remove(lineId));

  Future<Failure?> clear() => _apply(_repo.clear);

  Future<Failure?> applyCoupon(String code) => _apply(() => _repo.applyCoupon(code));

  Future<Failure?> removeCoupon() => _apply(_repo.removeCoupon);

  Future<Failure?> _apply(Future<Cart> Function() action) {
    // This build's own ref: once the session changes it is unmounted, and the
    // late answer must not put the last customer's cart back.
    final ref = this.ref;
    return runMutation(() async {
      final cart = await action();
      if (ref.mounted) state = AsyncData(cart);
    });
  }
}

final cartViewModelProvider = AsyncNotifierProvider<CartViewModel, Cart>(CartViewModel.new);

/// The header badge: number of items, 0 while loading or on error.
final cartCountProvider = Provider<int>((ref) => ref.watch(cartViewModelProvider).currentValue?.totals.itemCount ?? 0);

import 'cart.dart';

/// The cart of an approved customer; the server refuses anyone else. [pincode] adds the
/// delivery charge to the totals preview.
abstract interface class CartRepository {
  Future<Cart> get({String? pincode});

  /// [quantity] follows the variant's `QuantityRule`; the server refuses any other.
  Future<Cart> add(int variantId, {required int quantity});
  Future<Cart> updateQuantity(int lineId, int quantity);
  Future<Cart> remove(int lineId);
  Future<Cart> clear();
  Future<Cart> applyCoupon(String code);
  Future<Cart> removeCoupon();
}

/// Folds the cart an older app version built for a guest into the customer's,
/// if this device still holds one. Separate from [CartRepository] because only
/// the first load needs it.
abstract interface class CartMerger {
  Future<void> mergeGuestCart();
}

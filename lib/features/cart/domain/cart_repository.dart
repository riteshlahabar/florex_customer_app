import 'cart.dart';

/// The cart, for guests and signed-in customers alike. [pincode] adds the
/// delivery charge to the totals preview.
abstract interface class CartRepository {
  Future<Cart> get({String? pincode});
  Future<Cart> add(int variantId, {int quantity = 1});
  Future<Cart> updateQuantity(int lineId, int quantity);
  Future<Cart> remove(int lineId);
  Future<Cart> clear();
  Future<Cart> applyCoupon(String code);
  Future<Cart> removeCoupon();
}

/// Folds the guest cart into the customer's after sign-in. Separate from
/// [CartRepository] because only the sign-in flow needs it.
abstract interface class CartMerger {
  Future<void> mergeGuestCart();
}

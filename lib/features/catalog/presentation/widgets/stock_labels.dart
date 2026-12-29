import '../../domain/product_card.dart';

/// "Low stock": some are left, but not many. Never how many.
const lowStockLabel = 'Low stock';

/// What a card says about its product's stock, so the grid, the home cards and
/// the wishlist word it the same way.
extension ProductCardStockLabels on ProductCard {
  /// Why the product cannot be bought, or null when it can.
  String? get notBuyableLabel {
    if (!isAvailable) return 'Sold out';
    if (!isInStock) return 'Out of Stock';
    return null;
  }

  /// The label over the photo, or null when there is plenty.
  String? get stockLabel => notBuyableLabel ?? (isLowStock ? lowStockLabel : null);

  /// The label on the card's add button.
  String get addLabel => notBuyableLabel ?? 'Add to cart';
}

import '../../domain/product_card.dart';

/// What a card says when its product cannot be bought, so the grid, the home
/// cards and the wishlist word it the same way.
extension ProductCardStockLabels on ProductCard {
  /// The badge over the photo, or null when the product can be bought.
  String? get notBuyableLabel {
    if (!isAvailable) return 'Sold out';
    if (!isInStock) return 'Out of Stock';
    return null;
  }

  /// The label on the card's add button.
  String get addLabel => notBuyableLabel ?? 'Add to cart';
}

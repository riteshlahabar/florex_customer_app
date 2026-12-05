import '../../../core/network/api_response.dart';
import '../../catalog/domain/product_card.dart';

/// The signed-in customer's saved products.
abstract interface class WishlistRepository {
  Future<Paged<ProductCard>> list({int page = 1});
  Future<void> add(int productId);
  Future<void> remove(int productId);
}

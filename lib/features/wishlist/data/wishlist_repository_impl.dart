import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';
import '../../catalog/domain/product_card.dart';
import '../domain/wishlist_repository.dart';

class WishlistRepositoryImpl implements WishlistRepository {
  WishlistRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Paged<ProductCard>> list({int page = 1}) async {
    final response = await _api.get('/wishlist', query: {'page': page});
    return Paged(
      items: response.objects.map(ProductCard.fromJson).toList(growable: false),
      meta: PageMeta.fromMeta(response.meta),
    );
  }

  @override
  Future<void> add(int productId) => _api.post('/wishlist', body: {'product_id': productId});

  @override
  Future<void> remove(int productId) => _api.delete('/wishlist/$productId');
}

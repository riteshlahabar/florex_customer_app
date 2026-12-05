import '../../../core/network/api_response.dart';
import '../domain/catalog_repository.dart';
import '../domain/category.dart';
import '../domain/product_card.dart';
import '../domain/product_detail.dart';
import '../domain/product_query.dart';
import '../domain/review.dart';
import '../domain/review_repository.dart';
import 'catalog_remote_data_source.dart';

class CatalogRepositoryImpl implements CatalogRepository, ReviewRepository {
  CatalogRepositoryImpl(this._remote);

  final CatalogRemoteDataSource _remote;

  @override
  Future<List<Category>> categories() async =>
      (await _remote.categories()).objects.map(Category.fromJson).toList(growable: false);

  @override
  Future<List<Colour>> colours() async =>
      (await _remote.colours()).objects.map(Colour.fromJson).toList(growable: false);

  @override
  Future<Paged<ProductCard>> products(ProductQuery query, {int page = 1}) async =>
      _paged(await _remote.products(query.toQuery(page: page)), ProductCard.fromJson);

  @override
  Future<ProductDetail> product(String slug) async => ProductDetail.fromJson((await _remote.product(slug)).object);

  @override
  Future<Paged<ProductCard>> search(String term, {int page = 1}) async =>
      _paged(await _remote.search(term.trim(), page), ProductCard.fromJson);

  @override
  Future<Paged<Review>> reviews(String productSlug, {int page = 1}) async =>
      _paged(await _remote.reviews(productSlug, page), Review.fromJson);

  @override
  Future<void> submit(String productSlug, {required int rating, String? body}) async {
    await _remote.submitReview(productSlug, {
      'rating': rating,
      if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
    });
  }

  Paged<T> _paged<T>(ApiResponse response, T Function(Map<String, dynamic>) parse) => Paged(
        items: response.objects.map(parse).toList(growable: false),
        meta: PageMeta.fromMeta(response.meta),
      );
}

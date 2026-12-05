import '../../../core/network/api_response.dart';
import 'category.dart';
import 'product_card.dart';
import 'product_detail.dart';
import 'product_query.dart';

/// Browsing the catalogue. View-models depend on this, never on HTTP.
abstract interface class CatalogRepository {
  Future<List<Category>> categories();
  Future<List<Colour>> colours();
  Future<Paged<ProductCard>> products(ProductQuery query, {int page = 1});
  Future<ProductDetail> product(String slug);
  Future<Paged<ProductCard>> search(String term, {int page = 1});
}

import '../../../core/network/api_client.dart';
import '../../../core/network/api_response.dart';

/// Raw catalogue endpoints. Returns envelopes; the repository maps them.
abstract interface class CatalogRemoteDataSource {
  Future<ApiResponse> categories();
  Future<ApiResponse> colours();
  Future<ApiResponse> products(Map<String, dynamic> query);
  Future<ApiResponse> product(String slug);
  Future<ApiResponse> search(String term, int page);
  Future<ApiResponse> reviews(String slug, int page);
  Future<ApiResponse> submitReview(String slug, Map<String, dynamic> body);
}

class ApiCatalogRemoteDataSource implements CatalogRemoteDataSource {
  ApiCatalogRemoteDataSource(this._api);

  final ApiClient _api;

  @override
  Future<ApiResponse> categories() => _api.get('/categories');

  @override
  Future<ApiResponse> colours() => _api.get('/colours');

  @override
  Future<ApiResponse> products(Map<String, dynamic> query) => _api.get('/products', query: query);

  @override
  Future<ApiResponse> product(String slug) => _api.get('/products/${Uri.encodeComponent(slug)}');

  @override
  Future<ApiResponse> search(String term, int page) => _api.get('/search', query: {'q': term, 'page': page});

  @override
  Future<ApiResponse> reviews(String slug, int page) =>
      _api.get('/products/${Uri.encodeComponent(slug)}/reviews', query: {'page': page});

  @override
  Future<ApiResponse> submitReview(String slug, Map<String, dynamic> body) =>
      _api.post('/products/${Uri.encodeComponent(slug)}/reviews', body: body);
}

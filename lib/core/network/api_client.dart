import 'api_response.dart';

/// The one HTTP abstraction data sources depend on.
///
/// Every method returns a decoded success envelope or throws a `Failure` -
/// never a transport-specific exception.
abstract interface class ApiClient {
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query});

  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query});

  Future<ApiResponse> patch(String path, {Object? body, Map<String, dynamic>? query});

  Future<ApiResponse> delete(String path, {Map<String, dynamic>? query});
}

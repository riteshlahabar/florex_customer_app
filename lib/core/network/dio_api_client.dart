import 'package:dio/dio.dart';

import '../error/error_mapper.dart';
import 'api_client.dart';
import 'api_response.dart';
import 'file_upload_client.dart';

/// [ApiClient] and [FileUploadClient] over Dio. Headers, auth, the old
/// cart token and token refresh are interceptors added when the Dio instance is built
/// (see `core_providers`).
class DioApiClient implements ApiClient, FileUploadClient {
  DioApiClient(this._dio, {this._mapper = const ErrorMapper()});

  final Dio _dio;
  final ErrorMapper _mapper;

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<Object?>(path, queryParameters: query));

  @override
  Future<ApiResponse> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _send(() => _dio.post<Object?>(path, data: body, queryParameters: query));

  @override
  Future<ApiResponse> patch(String path, {Object? body, Map<String, dynamic>? query}) =>
      _send(() => _dio.patch<Object?>(path, data: body, queryParameters: query));

  @override
  Future<ApiResponse> delete(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.delete<Object?>(path, queryParameters: query));

  /// Dio sets the multipart content type and boundary itself for [FormData].
  @override
  Future<ApiResponse> upload(String path, {required String field, required List<int> bytes, required String filename}) =>
      _send(() => _dio.post<Object?>(
            path,
            data: FormData.fromMap({
              field: MultipartFile.fromBytes(bytes, filename: filename, contentType: _imageTypeOf(filename)),
            }),
          ));

  /// The image type the file name says; null leaves it to the server to sniff.
  static DioMediaType? _imageTypeOf(String filename) => switch (filename.split('.').last.toLowerCase()) {
        'jpg' || 'jpeg' => DioMediaType('image', 'jpeg'),
        'png' => DioMediaType('image', 'png'),
        'webp' => DioMediaType('image', 'webp'),
        _ => null,
      };

  Future<ApiResponse> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      final body = response.data;
      if (body is! Map<String, dynamic>) throw const FormatException('Response is not a JSON object.');
      final meta = body['meta'];
      return ApiResponse(
        data: body['data'],
        meta: meta is Map<String, dynamic> ? meta : const {},
        statusCode: response.statusCode ?? 200,
      );
    } catch (error) {
      throw _mapper.map(error);
    }
  }
}

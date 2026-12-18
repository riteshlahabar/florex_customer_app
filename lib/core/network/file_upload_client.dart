import 'api_response.dart';

/// Sends one file as `multipart/form-data`.
///
/// Kept apart from [ApiClient] (interface segregation): only the few
/// repositories that upload depend on it, and the many fakes of `ApiClient`
/// in the tests do not have to grow an upload method they never use.
abstract interface class FileUploadClient {
  /// POSTs [bytes] as the form field [field], named [filename]. Returns the
  /// decoded success envelope or throws a `Failure`, like [ApiClient].
  Future<ApiResponse> upload(String path, {required String field, required List<int> bytes, required String filename});
}

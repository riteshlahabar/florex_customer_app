import 'package:dio/dio.dart';

import '../types/money.dart';
import 'error_code.dart';
import 'failure.dart';

/// Turns any error from the HTTP layer into a typed [Failure], using the API
/// error envelope `{ "error": { "code", "message", "errors" } }`.
class ErrorMapper {
  const ErrorMapper();

  Failure map(Object error) {
    if (error is Failure) return error;
    if (error is FormatException) return const UnexpectedFailure();
    if (error is! DioException) return const UnexpectedFailure();

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
      case DioExceptionType.badResponse:
        break;
    }

    final response = error.response;
    if (response == null) return const NetworkFailure();
    return fromResponse(response.statusCode ?? 0, response.data, response.headers);
  }

  Failure fromResponse(int status, Object? body, Headers? headers) {
    final envelope = body is Map<String, dynamic> ? body['error'] : null;
    final error = envelope is Map<String, dynamic> ? envelope : const <String, dynamic>{};
    final code = error['code'] is String ? error['code'] as String : '';
    final message = error['message'] is String ? error['message'] as String : null;
    final fields = _fieldErrors(error['errors']);

    if (code == ErrorCode.priceChanged) {
      final expected = Money.maybe(error['expected_total']);
      final actual = Money.maybe(error['actual_total']);
      if (expected != null && actual != null) {
        return PriceChangedFailure(message ?? 'The total has changed.', expected: expected, actual: actual);
      }
    }

    return switch (code) {
      ErrorCode.unauthenticated => const UnauthenticatedFailure(),
      ErrorCode.notFound => const NotFoundFailure(),
      ErrorCode.validationFailed => ValidationFailure(message ?? 'Please check the highlighted fields.', fieldErrors: fields),
      ErrorCode.rateLimited => RateLimitedFailure(message ?? 'Too many attempts. Please wait a moment.', retryAfter: _retryAfter(headers)),
      // A throttled sign-in code is a wait, not a form error: the cooldown
      // comes in the body as `error.retry_after` seconds, not in a header.
      ErrorCode.otpThrottled => RateLimitedFailure(
          message ?? 'A code was just sent. Please wait before asking for another.',
          retryAfter: _retryAfterSeconds(error['retry_after']) ?? _retryAfter(headers),
        ),
      ErrorCode.serviceUnavailable => ServiceUnavailableFailure(message ?? 'This is not available right now.'),
      ErrorCode.serverError || ErrorCode.forbidden => const UnexpectedFailure(),
      '' => _byStatus(status, headers),
      _ => BusinessRuleFailure(
          code,
          message ?? 'That could not be completed.',
          fieldErrors: fields,
          available: error['available'] is num ? (error['available'] as num).toInt() : null,
        ),
    };
  }

  Failure _byStatus(int status, Headers? headers) => switch (status) {
        401 => const UnauthenticatedFailure(),
        404 => const NotFoundFailure(),
        429 => RateLimitedFailure('Too many attempts. Please wait a moment.', retryAfter: _retryAfter(headers)),
        503 => const ServiceUnavailableFailure(),
        _ => const UnexpectedFailure(),
      };

  Map<String, List<String>> _fieldErrors(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is List)
          entry.key as String: (entry.value as List).whereType<String>().toList(growable: false),
    };
  }

  /// `error.retry_after`, a number of seconds in the error body.
  Duration? _retryAfterSeconds(Object? raw) {
    final seconds = raw is num ? raw.toInt() : int.tryParse('$raw');
    return seconds == null || seconds <= 0 ? null : Duration(seconds: seconds);
  }

  Duration? _retryAfter(Headers? headers) {
    final seconds = int.tryParse(headers?.value('retry-after') ?? '');
    return seconds == null ? null : Duration(seconds: seconds);
  }
}

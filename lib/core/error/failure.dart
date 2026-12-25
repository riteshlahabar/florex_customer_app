import 'package:flutter/foundation.dart';

import '../types/money.dart';

/// Every error a repository can raise. View-models catch [Failure] and show
/// [message]; widgets never see a Dio type.
///
/// Sealed, so a `switch` over failures is checked for completeness.
@immutable
sealed class Failure implements Exception {
  const Failure(this.message);

  /// Safe to show the customer: the server's message, or a generic line.
  final String message;

  /// The server's message for [field], when it named one.
  String? messageFor(String field) => switch (this) {
        ValidationFailure(:final fieldErrors) ||
        BusinessRuleFailure(:final fieldErrors) =>
          fieldErrors[field]?.firstOrNull,
        _ => null,
      };

  @override
  String toString() => '$runtimeType: $message';
}

/// No connection, DNS failure, or a timeout.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection. Please try again.']);
}

/// The session is missing, expired or revoked - sign in again.
final class UnauthenticatedFailure extends Failure {
  const UnauthenticatedFailure([super.message = 'Please sign in to continue.']);
}

/// Field errors keyed by field name, for inline highlighting.
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {this.fieldErrors = const {}});

  final Map<String, List<String>> fieldErrors;

  String? firstErrorFor(String field) => fieldErrors[field]?.firstOrNull;
}

/// A business rule refused the request (PIN, date, slot, coupon...).
/// [code] is the stable `ErrorCode` to switch on.
final class BusinessRuleFailure extends Failure {
  const BusinessRuleFailure(this.code, super.message, {this.fieldErrors = const {}, this.available});

  final String code;
  final Map<String, List<String>> fieldErrors;

  /// For `OUT_OF_STOCK`: how many the server can still supply (0 = none).
  final int? available;
}

/// `PRICE_CHANGED` (409): the total moved since the quote. Show both and ask
/// the customer to confirm again.
final class PriceChangedFailure extends Failure {
  const PriceChangedFailure(super.message, {required this.expected, required this.actual});

  final Money expected;
  final Money actual;
}

/// 404 - not found, or not the caller's.
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'That could not be found.']);
}

/// 429 - throttled. [retryAfter] comes from the `Retry-After` header.
final class RateLimitedFailure extends Failure {
  const RateLimitedFailure(super.message, {this.retryAfter});

  final Duration? retryAfter;
}

/// A dependency is not configured yet (Firebase, Razorpay) or is down.
final class ServiceUnavailableFailure extends Failure {
  const ServiceUnavailableFailure([super.message = 'This is not available right now.']);
}

/// Anything else, including a response that did not match the contract.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Something went wrong. Please try again.']);
}

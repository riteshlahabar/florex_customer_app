import '../error/failure.dart';

/// Riverpod retries failed providers by default. Only a network blip is worth
/// retrying; a 404, a validation error or an expired session never succeeds
/// on a second try, and retrying a rate limit makes it worse.
Duration? retryOnlyNetworkFailures(int retryCount, Object error) {
  if (error is! NetworkFailure || retryCount >= 3) return null;
  return Duration(milliseconds: 400 * (1 << retryCount));
}

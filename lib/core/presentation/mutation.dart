import '../error/error_mapper.dart';
import '../error/failure.dart';

/// Runs a write and returns the [Failure], or null on success.
///
/// View-models use this for actions (add to cart, cancel order...) so a failed
/// action reports its message without wiping the data already on screen.
Future<Failure?> runMutation(Future<void> Function() action, {ErrorMapper mapper = const ErrorMapper()}) async {
  try {
    await action();
    return null;
  } catch (error) {
    return mapper.map(error);
  }
}

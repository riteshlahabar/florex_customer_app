import 'dart:async';

/// Broadcasts that the session ended underneath the app (refresh failed), so
/// the auth view-model can drop to signed-out without the HTTP layer knowing
/// about view-models.
class SessionExpirySignal {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void notify() => _controller.add(null);

  Future<void> dispose() => _controller.close();
}

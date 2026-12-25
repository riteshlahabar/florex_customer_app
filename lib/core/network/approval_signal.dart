import 'dart:async';

/// Broadcasts that the server refused a call because FLOREX has not approved
/// this customer (`APPROVAL_REQUIRED`), so the app can open the account status
/// without the HTTP layer knowing about screens.
class ApprovalRequiredSignal {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void notify() => _controller.add(null);

  Future<void> dispose() => _controller.close();
}

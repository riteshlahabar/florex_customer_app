import '../../notifications/domain/push.dart';

/// What happens right after a successful sign-in: this device is registered
/// for push. Best effort - a failure here must not undo the sign-in.
class PostSignInTasks {
  const PostSignInTasks({required this.pushTokens, required this.devices});

  final PushTokenProvider pushTokens;
  final DeviceRegistrar devices;

  Future<void> run() async {
    try {
      final token = await pushTokens.currentToken();
      if (token != null) await devices.register(token);
    } catch (_) {
      // Logged by the HTTP layer in debug; never surfaced as a sign-in error.
    }
  }
}

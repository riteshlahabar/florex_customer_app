import '../../cart/domain/cart_repository.dart';
import '../../notifications/domain/push.dart';

/// What happens right after a successful sign-in: the guest cart is folded
/// in and this device is registered for push. Each step is best effort - a
/// failure here must not undo the sign-in.
class PostSignInTasks {
  const PostSignInTasks({required this.cart, required this.pushTokens, required this.devices});

  final CartMerger cart;
  final PushTokenProvider pushTokens;
  final DeviceRegistrar devices;

  Future<void> run() async {
    await _quietly(cart.mergeGuestCart);
    final token = await pushTokens.currentToken();
    if (token != null) await _quietly(() => devices.register(token));
  }

  Future<void> _quietly(Future<void> Function() step) async {
    try {
      await step();
    } catch (_) {
      // Logged by the HTTP layer in debug; never surfaced as a sign-in error.
    }
  }
}

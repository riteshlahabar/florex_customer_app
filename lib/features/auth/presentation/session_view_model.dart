import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/error/failure.dart';
import '../../cart/presentation/cart_view_model.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../domain/sign_in_mode.dart';
import '../domain/user.dart';
import 'auth_providers.dart';

/// Who is signed in: `null` for a guest. The single source of truth for auth
/// state; screens watch this and never read the token store.
class SessionViewModel extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final expiry = ref.watch(sessionExpiryProvider).stream.listen((_) => state = const AsyncData(null));
    ref.onDispose(expiry.cancel);

    final auth = ref.watch(authRepositoryProvider);
    if (!await auth.hasSession()) return null;
    try {
      await auth.refreshIfExpiringSoon();
      return await ref.read(profileRepositoryProvider).me();
    } on UnauthenticatedFailure {
      return null;
    }
  }

  /// Exchanges a verified one-time code for a session.
  ///
  /// [email] must be the address the code was emailed to; the server checks
  /// the pair and issues the session for its own verified address, not for
  /// whatever this call claims.
  Future<void> signIn({required String email, required String code, required SignInMode mode, String? name}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await ref.read(authRepositoryProvider).verifyOtp(email: email, code: code, mode: mode, name: name);
      await ref.read(postSignInTasksProvider).run();
      ref.invalidate(cartViewModelProvider);
      return user;
    });
  }

  Future<void> signOut() async {
    final deviceToken = await ref.read(pushTokenProvider).currentToken();
    try {
      await ref.read(authRepositoryProvider).signOut(deviceToken: deviceToken);
    } on Failure {
      // The local session is cleared regardless; a network error must not
      // leave the customer signed in on this device.
    }
    state = const AsyncData(null);
    ref.invalidate(cartViewModelProvider);
  }

  /// After a profile edit.
  void updateUser(User user) => state = AsyncData(user);
}

final sessionViewModelProvider = AsyncNotifierProvider<SessionViewModel, User?>(SessionViewModel.new);

/// Convenience for guards: true when a customer is signed in.
final isSignedInProvider = Provider<bool>((ref) => ref.watch(sessionViewModelProvider).value != null);

/// The signed-in customer's id, or null for a guest.
///
/// Every customer-scoped view-model (addresses, orders, wishlist,
/// notifications, profile) watches this in `build`, so its data is dropped
/// whenever the session changes - sign-out, expiry, or another account
/// signing in on the same device. One customer never sees another's data.
/// Only the id is selected, so a profile edit does not reload them all.
final sessionKeyProvider = Provider<int?>(
  (ref) => ref.watch(sessionViewModelProvider.select((session) => session.value?.id)),
);

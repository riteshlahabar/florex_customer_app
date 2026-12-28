import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../domain/sign_up_details.dart';
import '../domain/user.dart';
import 'auth_providers.dart';

/// Who is signed in: `null` for a guest. The single source of truth for auth
/// state and the approval status; screens watch this and never read the token
/// store.
class SessionViewModel extends AsyncNotifier<User?> {
  Future<Failure?>? _refreshing;

  @override
  Future<User?> build() async {
    final expiry = ref.watch(sessionExpiryProvider).stream.listen((_) => state = const AsyncData(null));
    ref.onDispose(expiry.cancel);
    // The server just said this customer is not approved: ask what changed.
    final refused = ref.watch(approvalRequiredSignalProvider).stream.listen((_) => refreshUser());
    ref.onDispose(refused.cancel);

    final auth = ref.watch(authRepositoryProvider);
    if (!await auth.hasSession()) return null;
    try {
      await auth.refreshIfExpiringSoon();
      return await ref.read(profileRepositoryProvider).me();
    } on UnauthenticatedFailure {
      return null;
    }
  }

  /// Exchanges a one-time code for a session. Throws the [Failure] of a refused
  /// code and leaves the current state alone.
  ///
  /// [phone] must be the number the code was sent to; the server checks the
  /// pair and issues the session for its own verified number.
  Future<void> signIn({required String phone, required String code, SignUpDetails? signUp}) async {
    final user = await ref.read(authRepositoryProvider).verifyOtp(phone: phone, code: code, signUp: signUp);
    state = AsyncData(user);
    await ref.read(postSignInTasksProvider).run();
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
  }

  /// Asks the server for the customer again, so an approval given meanwhile is
  /// noticed. Calls made while one is travelling share its answer.
  Future<Failure?> refreshUser() => _refreshing ??= _refreshUser().whenComplete(() => _refreshing = null);

  Future<Failure?> _refreshUser() async {
    if (state.hasError) {
      // The saved session could not be read earlier (no connection): try again.
      ref.invalidateSelf();
      return null;
    }
    final before = state.value;
    if (before == null) return null;
    return runMutation(() async {
      final user = await ref.read(profileRepositoryProvider).me();
      // A sign-out or a profile save that finished meanwhile is newer.
      if (ref.mounted && identical(state.value, before)) state = AsyncData(user);
    });
  }

  /// The account and every session of it are gone on the server, and the token
  /// is cleared here: nothing is left to sign out of.
  void accountDeleted() => state = const AsyncData(null);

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

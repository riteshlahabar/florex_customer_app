import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../../core/error/failure.dart';
import '../../cart/presentation/cart_view_model.dart';
import '../../notifications/presentation/notification_providers.dart';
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

  /// Exchanges a verified Firebase ID token for a session.
  Future<void> signIn(String firebaseIdToken, {String? name}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await ref.read(authRepositoryProvider).signIn(firebaseIdToken, name: name);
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

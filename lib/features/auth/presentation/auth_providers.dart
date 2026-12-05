import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../data/auth_repository_impl.dart';
import '../domain/auth_repository.dart';
import '../domain/phone_auth.dart';
import '../domain/post_sign_in.dart';

final _authRepositoryImplProvider = Provider<AuthRepositoryImpl>(
  (ref) => AuthRepositoryImpl(
    api: ref.watch(apiClientProvider),
    sessions: ref.watch(sessionStoreProvider),
    refresher: ref.watch(tokenRefresherProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) => ref.watch(_authRepositoryImplProvider));

final profileRepositoryProvider = Provider<ProfileRepository>((ref) => ref.watch(_authRepositoryImplProvider));

/// The local test sign-in can only ever be bound in a debug build, and only
/// when asked for with `--dart-define=FLOREX_LOCAL_OTP=true`.
final phoneAuthProvider = Provider<PhoneAuthProvider>((ref) {
  const localOtp = bool.fromEnvironment('FLOREX_LOCAL_OTP');
  if (kDebugMode && localOtp) return LocalDevPhoneAuth();
  return const UnconfiguredPhoneAuth();
});

final postSignInTasksProvider = Provider<PostSignInTasks>(
  (ref) => PostSignInTasks(
    cart: ref.watch(cartMergerProvider),
    pushTokens: ref.watch(pushTokenProvider),
    devices: ref.watch(deviceRegistrarProvider),
  ),
);

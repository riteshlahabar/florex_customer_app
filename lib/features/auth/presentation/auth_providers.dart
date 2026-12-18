import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/core_providers.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../data/auth_repository_impl.dart';
import '../data/avatar_repository_impl.dart';
import '../data/image_picker_photo_picker.dart';
import '../domain/auth_repository.dart';
import '../domain/post_sign_in.dart';
import '../domain/profile_photo.dart';

final _authRepositoryImplProvider = Provider<AuthRepositoryImpl>(
  (ref) => AuthRepositoryImpl(
    api: ref.watch(apiClientProvider),
    sessions: ref.watch(sessionStoreProvider),
    refresher: ref.watch(tokenRefresherProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) => ref.watch(_authRepositoryImplProvider));

final profileRepositoryProvider = Provider<ProfileRepository>((ref) => ref.watch(_authRepositoryImplProvider));

final avatarRepositoryProvider = Provider<AvatarRepository>(
  (ref) => AvatarRepositoryImpl(api: ref.watch(apiClientProvider), uploads: ref.watch(fileUploadClientProvider)),
);

final photoPickerProvider = Provider<PhotoPicker>((ref) => ImagePickerPhotoPicker());

/*
 | There is no auth SDK provider any more, and no local sign-in bypass.
 | FLOREX issues the code itself, so a developer machine exercises the real
 | path: with MAIL_MAILER=log the backend writes the code to its own log.
 | Nothing here behaves differently in debug.
 */

final postSignInTasksProvider = Provider<PostSignInTasks>(
  (ref) => PostSignInTasks(
    cart: ref.watch(cartMergerProvider),
    pushTokens: ref.watch(pushTokenProvider),
    devices: ref.watch(deviceRegistrarProvider),
  ),
);

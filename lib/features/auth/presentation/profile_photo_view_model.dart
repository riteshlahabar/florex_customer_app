import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/presentation/mutation.dart';
import '../domain/profile_photo.dart';
import '../domain/user.dart';
import 'auth_providers.dart';
import 'session_view_model.dart';

/// The profile photo control's state: busy while uploading or removing, and
/// the last error to show under the photo.
@immutable
class ProfilePhotoState {
  const ProfilePhotoState({this.isBusy = false, this.error});

  final bool isBusy;
  final String? error;
}

/// Changes or removes the profile photo.
///
/// Picking happens before the busy state starts, so the spinner only shows
/// while the photo is actually travelling. A photo still over the limit after
/// the device reduced it is refused here, without a pointless upload.
class ProfilePhotoViewModel extends Notifier<ProfilePhotoState> {
  static const tooLargeMessage = 'Please choose a photo under 2 MB.';

  @override
  ProfilePhotoState build() {
    ref.watch(sessionKeyProvider);
    return const ProfilePhotoState();
  }

  /// Returns true when the photo changed; false when the customer backed out
  /// or it failed (the error is then in [state]).
  Future<bool> change(PhotoSource source) async {
    if (state.isBusy) return false;
    state = const ProfilePhotoState();

    PickedPhoto? photo;
    final pickFailure = await runMutation(() async => photo = await ref.read(photoPickerProvider).pick(source));
    if (!ref.mounted) return false;
    if (pickFailure != null) return _fail(pickFailure);

    final picked = photo;
    if (picked == null) return false;
    if (picked.isTooLarge) {
      state = const ProfilePhotoState(error: tooLargeMessage);
      return false;
    }
    return _run(() => ref.read(avatarRepositoryProvider).uploadAvatar(picked));
  }

  Future<bool> remove() async {
    if (state.isBusy) return false;
    return _run(() => ref.read(avatarRepositoryProvider).removeAvatar());
  }

  Future<bool> _run(Future<User> Function() call) async {
    state = const ProfilePhotoState(isBusy: true);
    final failure = await runMutation(() async {
      final user = await call();
      ref.read(sessionViewModelProvider.notifier).updateUser(user);
    });
    if (!ref.mounted) return failure == null;
    if (failure != null) return _fail(failure);
    state = const ProfilePhotoState();
    return true;
  }

  /// The server's own words: the `photo` field's message when it sent one.
  bool _fail(Failure failure) {
    final message = failure is ValidationFailure ? failure.firstErrorFor('photo') ?? failure.message : failure.message;
    state = ProfilePhotoState(error: message);
    return false;
  }
}

final profilePhotoViewModelProvider =
    NotifierProvider.autoDispose<ProfilePhotoViewModel, ProfilePhotoState>(ProfilePhotoViewModel.new);

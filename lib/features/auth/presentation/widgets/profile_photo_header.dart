import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/toast.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/types/mobile_number.dart';
import '../../domain/profile_photo.dart';
import '../../domain/user.dart';
import '../profile_photo_view_model.dart';
import 'user_avatar.dart';

/// The top of the profile: the photo with its camera button, the name and
/// the mobile number.
class ProfilePhotoHeader extends ConsumerWidget {
  const ProfilePhotoHeader({required this.user, super.key});

  final User user;

  static const _size = 108.0;

  Future<void> _openOptions(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<_PhotoAction>(
      context: context,
      showDragHandle: true,
      builder: (_) => _PhotoOptions(canRemove: user.avatarUrl != null),
    );
    if (choice == null || !context.mounted) return;

    final viewModel = ref.read(profilePhotoViewModelProvider.notifier);
    final changed = switch (choice) {
      _PhotoAction.gallery => await viewModel.change(PhotoSource.gallery),
      _PhotoAction.camera => await viewModel.change(PhotoSource.camera),
      _PhotoAction.remove => await viewModel.remove(),
    };
    if (changed && context.mounted) {
      showToast(context, choice == _PhotoAction.remove ? 'Profile photo removed' : 'Profile photo updated');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(profilePhotoViewModelProvider);

    return Container(
      padding: const EdgeInsets.fromLTRB(AppDimens.gapLg, AppDimens.gapXl, AppDimens.gapLg, AppDimens.gapLg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.blushStrong, AppColors.blushTint],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          SizedBox(
            width: _size + 24,
            height: _size + 8,
            child: Stack(
              alignment: Alignment.center,
              children: [
                UserAvatar(name: user.name, url: user.avatarUrl, size: _size),
                if (photo.isBusy)
                  Container(
                    width: _size,
                    height: _size,
                    decoration: const BoxDecoration(color: Color(0x88321B28), shape: BoxShape.circle),
                    child: const Center(
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.card),
                      ),
                    ),
                  ),
                // Sat outside the circle's right edge, so it never covers the
                // second initial of a photo-less avatar.
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: _CameraButton(onPressed: photo.isBusy ? null : () => _openOptions(context, ref)),
                ),
              ],
            ),
          ),
          if (photo.error case final String error) ...[
            const SizedBox(height: AppDimens.gapSm),
            Text(error, style: AppText.micro.copyWith(color: AppColors.danger), textAlign: TextAlign.center),
          ],
          const SizedBox(height: AppDimens.gapMd),
          Text(user.displayName, style: AppText.h3, textAlign: TextAlign.center, maxLines: 2),
          const SizedBox(height: 4),
          Text(
            switch (user.phone) {
              final String phone => MobileNumber.display(phone),
              null => user.email,
            },
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
          if (user.joinedOn case final joined?) ...[
            const SizedBox(height: AppDimens.gapSm),
            Text('CUSTOMER SINCE ${joined.display}', style: AppText.nano.copyWith(letterSpacing: 1.1)),
          ],
        ],
      ),
    );
  }
}

class _CameraButton extends StatelessWidget {
  const _CameraButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.plum,
        shape: const CircleBorder(side: BorderSide(color: AppColors.card, width: 2)),
        child: IconButton(
          onPressed: onPressed,
          tooltip: 'Change profile photo',
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.photo_camera_outlined, size: 15, color: AppColors.card),
        ),
      );
}

enum _PhotoAction { gallery, camera, remove }

class _PhotoOptions extends StatelessWidget {
  const _PhotoOptions({required this.canRemove});

  final bool canRemove;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 0, AppDimens.gutter, AppDimens.gapLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Profile photo', style: AppText.h4),
              const SizedBox(height: 4),
              Text('JPG, PNG or WebP, up to 2 MB.', style: AppText.micro),
              const SizedBox(height: AppDimens.gapMd),
              _option(context, Icons.photo_library_outlined, 'Choose from gallery', _PhotoAction.gallery),
              _option(context, Icons.photo_camera_outlined, 'Take a photo', _PhotoAction.camera),
              if (canRemove)
                _option(context, Icons.delete_outline, 'Remove photo', _PhotoAction.remove, color: AppColors.danger),
            ],
          ),
        ),
      );

  Widget _option(BuildContext context, IconData icon, String label, _PhotoAction action, {Color color = AppColors.plum}) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(color: AppColors.blushTint, shape: BoxShape.circle),
          child: Icon(icon, size: 18, color: color),
        ),
        title: Text(label, style: AppText.label.copyWith(color: color)),
        onTap: () => Navigator.of(context).pop(action),
      );
}

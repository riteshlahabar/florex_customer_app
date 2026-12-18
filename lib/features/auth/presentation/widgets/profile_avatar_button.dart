import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';
import '../session_view_model.dart';
import 'user_avatar.dart';

/// The customer's photo at the start of the Home header - the same avatar the
/// drawer header shows. Tapping it opens Profile; a guest sees a plain person
/// avatar that opens Sign in instead. Both are pushed, so Back returns Home.
class ProfileAvatarButton extends ConsumerWidget {
  const ProfileAvatarButton({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionViewModelProvider).value;

    return Semantics(
      button: true,
      label: user == null ? 'Sign in' : 'Profile',
      child: Tooltip(
        message: user == null ? 'Sign in' : 'Profile',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.goTo(user == null ? Routes.signIn : Routes.profile),
          child: user == null
              ? _GuestAvatar(size: size)
              : UserAvatar(name: user.name, url: user.avatarUrl, size: size),
        ),
      ),
    );
  }
}

class _GuestAvatar extends StatelessWidget {
  const _GuestAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.blush,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.card, width: 2),
        ),
        child: Icon(Icons.person_outline, size: size * 0.55, color: AppColors.plum),
      );
}

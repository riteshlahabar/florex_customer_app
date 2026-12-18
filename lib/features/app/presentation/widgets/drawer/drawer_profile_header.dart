import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_dimens.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../auth/domain/user.dart';
import '../../../../auth/presentation/widgets/user_avatar.dart';

/// The top of the drawer: who is signed in, or an invitation to sign in.
class DrawerProfileHeader extends StatelessWidget {
  const DrawerProfileHeader({required this.user, required this.onProfile, required this.onSignIn, super.key});

  /// Null for a guest.
  final User? user;
  final VoidCallback onProfile;
  final VoidCallback onSignIn;

  static const _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.plum, AppColors.berry],
  );

  @override
  Widget build(BuildContext context) {
    final customer = user;
    final top = MediaQuery.paddingOf(context).top;

    return Container(
      padding: EdgeInsets.fromLTRB(AppDimens.gutter, top + AppDimens.gapXl, AppDimens.gutter, AppDimens.gapLg),
      decoration: const BoxDecoration(gradient: _gradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(name: customer?.name, url: customer?.avatarUrl, size: 66),
          const SizedBox(height: AppDimens.gapMd),
          Text(
            customer?.displayName ?? 'Welcome to FLOREX',
            style: AppText.h3.copyWith(color: AppColors.card),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            customer?.email ?? 'Sign in to track orders and keep your favourites.',
            style: AppText.micro.copyWith(color: AppColors.blushStrong),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimens.gapMd),
          _HeaderButton(
            label: customer == null ? 'SIGN IN' : 'VIEW PROFILE',
            icon: customer == null ? Icons.login : Icons.north_east,
            onPressed: customer == null ? onSignIn : onProfile,
          ),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: AppText.nano.copyWith(color: AppColors.plum, letterSpacing: 0.8)),
                const SizedBox(width: 6),
                Icon(icon, size: 12, color: AppColors.plum),
              ],
            ),
          ),
        ),
      );
}

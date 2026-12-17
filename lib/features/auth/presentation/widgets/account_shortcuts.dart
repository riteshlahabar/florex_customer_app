import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/router/app_routes.dart';
import '../../../app/presentation/router/navigation.dart';

/// The grid of account shortcuts.
///
/// One tile per screen that actually exists: orders, profile, addresses,
/// wishlist and notifications.
class AccountShortcuts extends StatelessWidget {
  const AccountShortcuts({this.unreadNotifications = 0, super.key});

  final int unreadNotifications;

  @override
  Widget build(BuildContext context) {
    final tiles = <_Shortcut>[
      const _Shortcut(
        icon: Icons.receipt_long_outlined,
        title: 'My Orders',
        subtitle: 'Track orders and delivery updates',
        route: Routes.orders,
      ),
      const _Shortcut(
        icon: Icons.person_outline,
        title: 'My Profile',
        subtitle: 'Manage your personal information',
        route: Routes.profile,
      ),
      const _Shortcut(
        icon: Icons.location_on_outlined,
        title: 'Saved Addresses',
        subtitle: 'Manage delivery locations',
        route: Routes.addresses,
      ),
      const _Shortcut(
        icon: Icons.favorite_border,
        title: 'My Wishlist',
        subtitle: 'Revisit your favourite flowers',
        route: Routes.wishlist,
      ),
      _Shortcut(
        icon: Icons.notifications_none,
        title: 'Notifications',
        subtitle: 'Order updates and important alerts',
        route: Routes.notifications,
        badge: unreadNotifications,
      ),
      const _Shortcut(
        icon: Icons.help_outline,
        title: 'Help & Support',
        subtitle: 'Questions, answers and contact',
        route: Routes.help,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        mainAxisExtent: 118,
      ),
      itemBuilder: (_, i) => tiles[i],
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
  final int badge;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.goTo(route),
    borderRadius: BorderRadius.circular(AppDimens.radiusLg),
    child: Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        boxShadow: AppDimens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.blushTint, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 16, color: AppColors.plum),
              ),
              if (badge > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    height: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: AppText.nano.copyWith(color: AppColors.card, fontSize: 8, letterSpacing: 0),
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(
            title,
            style: AppText.caption.copyWith(color: AppColors.plum, fontSize: 12, fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(subtitle, style: AppText.micro.copyWith(fontSize: 9), maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    ),
  );
}

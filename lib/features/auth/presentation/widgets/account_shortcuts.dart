import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/badges.dart';
import '../../../../core/presentation/widgets/equal_height_grid.dart';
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

    return EqualHeightGrid(
      spacing: 11,
      itemCount: tiles.length,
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
                  child: CountBadge(badge),
                ),
            ],
          ),
          const SizedBox(height: AppDimens.gapMd),
          Text(
            title,
            style: AppText.label.copyWith(color: AppColors.plum),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(subtitle, style: AppText.micro, maxLines: 4, overflow: TextOverflow.ellipsis),
        ],
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import '../../../../../core/presentation/widgets/badges.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_dimens.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// One row of the drawer menu: an icon in a blush tile, the label, and an
/// optional count.
class DrawerMenuItem extends StatelessWidget {
  const DrawerMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.badge = 0,
    this.color = AppColors.plum,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int badge;
  final Color color;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.gutter, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: AppColors.blushTint, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: AppDimens.gapMd),
              Expanded(
                child: Text(
                  title,
                  style: AppText.label.copyWith(color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badge > 0) ...[CountBadge(badge), const SizedBox(width: 6)],
              const Icon(Icons.chevron_right, size: 18, color: AppColors.faint),
            ],
          ),
        ),
      );
}

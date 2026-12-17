import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// The round, outlined icon button the design puts in every header.
///
/// [badge] draws the small count the cart and notification bells carry; a
/// count of 0 or null draws nothing.
class ToolButton extends StatelessWidget {
  const ToolButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.badge,
    this.size = AppDimens.toolSize,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final int? badge;
  final double size;

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: AppColors.card,
            shape: const CircleBorder(side: BorderSide(color: AppColors.lineWarm)),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              onPressed: onPressed,
              tooltip: tooltip,
              padding: EdgeInsets.zero,
              iconSize: size * 0.49,
              color: AppColors.plum,
              icon: Icon(icon),
            ),
          ),
          if (count > 0)
            Positioned(
              right: -2,
              top: -2,
              child: _Badge(count: count),
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 16),
        height: 16,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        child: Text(
          count > 99 ? '99+' : '$count',
          style: AppText.nano.copyWith(color: AppColors.card, letterSpacing: 0),
        ),
      );
}

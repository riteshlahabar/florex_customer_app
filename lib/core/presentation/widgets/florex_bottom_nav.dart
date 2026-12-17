import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// One destination in the bottom bar.
@immutable
class NavDestination {
  const NavDestination({required this.icon, required this.label, this.badge});

  final IconData icon;
  final String label;

  /// A count drawn over the icon (cart items). 0 or null draws nothing.
  final int? badge;
}

/// The five-tab bottom bar from the design: white, a top hairline, and the
/// active icon sitting on a blush pill.
///
/// A dumb widget - it is handed the index, the counts and a callback, so it
/// has no idea which feature owns which tab.
class FlorexBottomNav extends StatelessWidget {
  const FlorexBottomNav({
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    super.key,
  });

  final List<NavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: AppDimens.hairline),
          boxShadow: [
            BoxShadow(color: AppColors.shadowSoft, blurRadius: 25, offset: Offset(0, -8)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: AppDimens.bottomNavHeight,
            child: Row(
              children: [
                for (var i = 0; i < destinations.length; i++)
                  Expanded(
                    child: _NavItem(
                      destination: destinations[i],
                      isActive: i == currentIndex,
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.destination, required this.isActive, required this.onTap});

  final NavDestination destination;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.plum : AppColors.muted;
    final count = destination.badge ?? 0;

    return Semantics(
      selected: isActive,
      button: true,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: isActive ? AppColors.navActive : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(destination.icon, size: 19, color: color),
                  if (count > 0)
                    Positioned(
                      right: -7,
                      top: -4,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 14),
                        height: 14,
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.all(Radius.circular(7)),
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: AppText.nano.copyWith(
                            color: AppColors.card,
                            fontSize: 7,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              destination.label,
              style: AppText.navLabel.copyWith(color: color),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}

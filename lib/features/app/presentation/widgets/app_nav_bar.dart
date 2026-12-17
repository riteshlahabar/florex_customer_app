import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/florex_bottom_nav.dart';
import '../../../cart/presentation/cart_view_model.dart';
import 'nav_tabs.dart';

/// The bottom bar with its live cart badge.
///
/// [FlorexBottomNav] is a dumb widget by design, so this is the one place that
/// hands it the tabs and the cart count. Both the tab shell and the screens
/// pushed over it use this, which is why the badge stays right everywhere
/// rather than only on the five tabs.
class AppNavBar extends ConsumerWidget {
  const AppNavBar({required this.currentIndex, required this.onSelect, super.key});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartCountProvider);

    return FlorexBottomNav(
      currentIndex: currentIndex,
      onSelect: onSelect,
      destinations: [
        for (final tab in NavTab.values)
          tab.destination(badge: tab == NavTab.counted ? cartCount : null),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// The menu button that opens the app drawer.
///
/// The drawer belongs to the tab shell's Scaffold, which sits above each
/// screen's own Scaffold, so `Scaffold.of` (the nearest one) would miss it.
/// This looks up the tree for the first Scaffold that has a drawer and draws
/// nothing when there is none - a pushed screen or the sign-in screen - so a
/// header never offers a menu that cannot open.
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key});

  /// The Scaffold whose drawer this would open, or null.
  static ScaffoldState? drawerScaffoldOf(BuildContext context) {
    ScaffoldState? found;
    context.visitAncestorElements((element) {
      if (element is StatefulElement && element.state is ScaffoldState) {
        final scaffold = element.state as ScaffoldState;
        if (scaffold.hasDrawer) {
          found = scaffold;
          return false;
        }
      }
      return true;
    });
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = drawerScaffoldOf(context);
    if (scaffold == null) return const SizedBox.shrink();

    return IconButton(
      onPressed: scaffold.openDrawer,
      tooltip: 'Menu',
      icon: const Icon(Icons.menu_rounded, size: 24),
      color: AppColors.plum,
    );
  }
}

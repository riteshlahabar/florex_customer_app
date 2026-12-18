import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/phone_frame.dart';
import 'app_nav_bar.dart';
import 'drawer/app_drawer.dart';
import 'nav_tabs.dart';

/// Wraps the five bottom-bar tabs.
///
/// The shell keeps one navigator per tab, so going Home -> Product -> Cart and
/// back to Home lands where the customer left off. The tabs and the bar itself
/// come from [AppNavBar], which the pushed screens share through `NavScaffold`.
///
/// System Back on a tab other than Home goes to Home rather than closing the
/// app; only Back on Home leaves. A screen pushed over a tab is popped first,
/// because go_router asks the top-most navigator before this shell's route.
class TabShell extends StatelessWidget {
  const TabShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final onHome = shell.currentIndex == NavTab.home.index;

    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(NavTab.home.index);
      },
      child: PhoneFrame(
        child: Scaffold(
          // The menu: the button at the end of every tab's header opens this
          // drawer, so it slides in from that side.
          endDrawer: const AppDrawer(),
          body: shell,
          bottomNavigationBar: AppNavBar(
            currentIndex: shell.currentIndex,
            onSelect: (index) =>
                shell.goBranch(index, initialLocation: index == shell.currentIndex),
          ),
        ),
      ),
    );
  }
}

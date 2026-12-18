import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/phone_frame.dart';
import 'app_nav_bar.dart';
import 'drawer/app_drawer.dart';

/// Wraps the five bottom-bar tabs.
///
/// The shell keeps one navigator per tab, so going Home -> Product -> Cart and
/// back to Home lands where the customer left off. The tabs and the bar itself
/// come from [AppNavBar], which the pushed screens share through `NavScaffold`.
class TabShell extends StatelessWidget {
  const TabShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return PhoneFrame(
      child: Scaffold(
        // The menu: every tab's FlorexAppBar finds this drawer and opens it.
        drawer: const AppDrawer(),
        body: shell,
        bottomNavigationBar: AppNavBar(
          currentIndex: shell.currentIndex,
          onSelect: (index) =>
              shell.goBranch(index, initialLocation: index == shell.currentIndex),
        ),
      ),
    );
  }
}

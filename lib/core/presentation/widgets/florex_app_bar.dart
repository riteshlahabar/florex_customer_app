import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'app_menu_button.dart';

/// The Home header: the customer's photo at the start ([leading]), optional
/// tool buttons, and the menu button at the end, where the app drawer opens.
class FlorexAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FlorexAppBar({this.leading, this.actions = const [], super.key});

  /// Drawn at the start of the bar - Home passes the profile photo.
  final Widget? leading;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(70);

  @override
  Widget build(BuildContext context) {
    final hasMenu = AppMenuButton.drawerScaffoldOf(context) != null;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(bottom: AppDimens.hairline),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 70,
          child: Padding(
            // The menu icon carries its own padding, so the gutter shrinks to
            // keep the icon's glyph on the page margin.
            padding: EdgeInsets.only(left: AppDimens.gutter, right: hasMenu ? 6 : AppDimens.gutter),
            child: Row(
              children: [
                ?leading,
                const Spacer(),
                for (final action in actions)
                  Padding(
                    padding: const EdgeInsets.only(left: AppDimens.gapSm),
                    child: action,
                  ),
                if (hasMenu) const AppMenuButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The header of every other screen: a back chevron when the screen was
/// pushed, the screen's own title (one line, ellipsized), an optional trailing
/// action, and - on a tab with the drawer - the menu button at the end.
class FlorexTitleBar extends StatelessWidget implements PreferredSizeWidget {
  const FlorexTitleBar({
    required this.title,
    this.subtitle,
    this.trailing,
    this.onBack,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    final hasBack = onBack != null || Navigator.of(context).canPop();
    final hasMenu = !hasBack && AppMenuButton.drawerScaffoldOf(context) != null;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(bottom: AppDimens.hairline),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              if (hasBack)
                IconButton(
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  tooltip: 'Back',
                  icon: const Icon(Icons.chevron_left, size: 26),
                  color: AppColors.plum,
                )
              else
                const SizedBox(width: AppDimens.gutter),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.h4, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (subtitle case final String line)
                      Text(line, style: AppText.micro, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(left: AppDimens.gapSm, right: hasMenu ? 0 : AppDimens.gapMd),
                child: trailing ?? const SizedBox.shrink(),
              ),
              if (hasMenu)
                const Padding(padding: EdgeInsets.only(right: 6), child: AppMenuButton()),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'app_menu_button.dart';
import 'florex_logo.dart';

/// The header used by the browsing screens: the menu button (where the app
/// drawer is reachable), the wordmark, round tool buttons on the right, a
/// hairline underneath.
class FlorexAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FlorexAppBar({this.actions = const [], this.onLogoTap, this.onBack, super.key});

  final List<Widget> actions;
  final VoidCallback? onLogoTap;

  /// When set, a back arrow leads the bar (in place of the menu button) and
  /// calls this: for a pushed screen such as the product page.
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(70);

  @override
  Widget build(BuildContext context) {
    final hasMenu = onBack == null && AppMenuButton.drawerScaffoldOf(context) != null;
    final hasLeading = hasMenu || onBack != null;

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
            padding: EdgeInsets.only(left: hasLeading ? 6 : AppDimens.gutter, right: AppDimens.gutter),
            child: Row(
              children: [
                if (onBack case final VoidCallback back)
                  IconButton(
                    onPressed: back,
                    tooltip: 'Back',
                    icon: const Icon(Icons.chevron_left, size: 26),
                    color: AppColors.plum,
                  )
                else if (hasMenu)
                  const AppMenuButton(),
                InkWell(
                  onTap: onLogoTap,
                  child: const FlorexLogo(),
                ),
                const Spacer(),
                for (final action in actions)
                  Padding(
                    padding: const EdgeInsets.only(left: AppDimens.gapSm),
                    child: action,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The header used by the task screens (cart, checkout, address form): a back
/// chevron, a centred title, and an optional trailing action.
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
    final canPop = Navigator.of(context).canPop();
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
              if (onBack != null || canPop)
                IconButton(
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  tooltip: 'Back',
                  icon: const Icon(Icons.chevron_left, size: 26),
                  color: AppColors.plum,
                )
              else
                AppMenuButton.drawerScaffoldOf(context) == null
                    ? const SizedBox(width: AppDimens.gutter)
                    : const AppMenuButton(),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.h4, overflow: TextOverflow.ellipsis),
                    if (subtitle case final String line)
                      Text(line, style: AppText.micro, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: AppDimens.gapMd),
                child: trailing ?? const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

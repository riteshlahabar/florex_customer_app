import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/florex_app_bar.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../widgets/help_tab.dart';
import '../widgets/notifications_tab.dart';

/// "Notifications & Help", the two-tab screen from the design.
///
/// Both of the account's routes land here: `/account/notifications` opens on
/// the notifications tab, `/account/help` on help and FAQ.
class NotificationsHelpScreen extends ConsumerStatefulWidget {
  const NotificationsHelpScreen({this.initialTab = 0, super.key});

  /// 0 for notifications, 1 for help.
  final int initialTab;

  @override
  ConsumerState<NotificationsHelpScreen> createState() => _NotificationsHelpScreenState();
}

class _NotificationsHelpScreenState extends ConsumerState<NotificationsHelpScreen> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: FlorexTitleBar(title: _tab == 0 ? 'Notifications' : 'Help & FAQ'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(17, 17, 17, AppDimens.gapXl),
          children: [
            TintedPanel(
              color: const Color(0xFFFFF7FA),
              padding: const EdgeInsets.all(17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('HERE TO HELP', style: AppText.kickerSmall.copyWith(color: AppColors.accent)),
                  const SizedBox(height: AppDimens.gapSm),
                  Text('Stay informed.\nWe’re here for you.', style: AppText.h2),
                  const SizedBox(height: AppDimens.gapSm),
                  Text(
                    'Find your updates and answers to common questions about '
                    'shopping and delivery.',
                    style: AppText.caption,
                  ),
                  const SizedBox(height: 15),
                  _Tabs(
                    current: _tab,
                    onSelect: (index) => setState(() => _tab = index),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.gapLg),
            if (_tab == 0) const NotificationsTab() else const HelpTab(),
          ],
        ),
      );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  static const _labels = ['NOTIFICATIONS', 'HELP & FAQ'];

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFFBF2F6),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _labels.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == current ? AppColors.plum : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppDimens.radiusSm),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _labels[i],
                        style: AppText.micro.copyWith(
                          color: i == current ? AppColors.card : const Color(0xFF8B7782),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

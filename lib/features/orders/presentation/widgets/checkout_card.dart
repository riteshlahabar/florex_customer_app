import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// One numbered checkout card: a title with a rule under it, then content.
class CheckoutCard extends StatelessWidget {
  const CheckoutCard({
    required this.title,
    required this.child,
    this.trailing,
    super.key,
  });

  final String title;
  final Widget child;

  /// A "Change" link, where the customer can go back and edit the step.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: const Color(0xFFF0E4EA)),
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppDimens.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Row(
                children: [
                  // A long heading wraps (then ellipsizes) rather than
                  // running into the trailing link.
                  Expanded(
                    child: Text(title, style: AppText.h4, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  if (trailing case final Widget widget) ...[
                    const SizedBox(width: AppDimens.gapMd),
                    widget,
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 16),
            child,
          ],
        ),
      );
}

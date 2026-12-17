import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'panels.dart';

/// The soft blush band that heads every checkout screen: a kicker, a Playfair
/// title and one line of explanation.
class CheckoutHero extends StatelessWidget {
  const CheckoutHero({
    required this.title,
    required this.kicker,
    required this.intro,
    this.titleSize = 27,
    super.key,
  });

  final String title;
  final String kicker;
  final String intro;
  final double titleSize;

  @override
  Widget build(BuildContext context) => TintedPanel(
        color: const Color(0xFFFFF7FA),
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kicker.toUpperCase(),
              style: AppText.kickerSmall.copyWith(color: AppColors.accent),
            ),
            const SizedBox(height: AppDimens.gapSm),
            Text(title, style: AppText.h2.copyWith(fontSize: titleSize)),
            const SizedBox(height: AppDimens.gapSm),
            Text(intro, style: AppText.caption),
          ],
        ),
      );
}

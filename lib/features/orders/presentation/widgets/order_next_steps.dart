import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// "What happens next?" on the order placed screen: the payment comes first.
class OrderNextSteps extends StatelessWidget {
  const OrderNextSteps({super.key});

  static const _steps = [
    'Payment verification by FLOREX',
    'Order preparation and confirmation',
    'Delivery in your selected time slot',
  ];

  @override
  Widget build(BuildContext context) => FlorexCard(
        padding: const EdgeInsets.all(AppDimens.gapLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What happens next?', style: AppText.h4),
            const SizedBox(height: AppDimens.gapMd),
            for (final step in _steps)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimens.gapSm),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppDimens.gapMd),
                    Expanded(child: Text(step, style: AppText.caption)),
                  ],
                ),
              ),
          ],
        ),
      );
}

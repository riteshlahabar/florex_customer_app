import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// "What happens next?" on the order placed screen. A cash order waits for
/// FLOREX and is paid at the door; an online one waits for its payment.
class OrderNextSteps extends StatelessWidget {
  const OrderNextSteps({required this.isCod, super.key});

  final bool isCod;

  static const _cod = [
    'FLOREX checks and confirms your order',
    'Your flowers are prepared for the day you chose',
    'Delivery in your selected time slot - pay in cash when it arrives',
  ];

  static const _online = [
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
            for (final step in isCod ? _cod : _online)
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

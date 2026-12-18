import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/order_progress.dart';

/// Placed -> Confirmed -> Preparing -> Out for delivery -> Delivered, with
/// the steps done filled in and the current one ringed.
class OrderProgressStepper extends StatelessWidget {
  const OrderProgressStepper({required this.stage, super.key});

  final OrderStage stage;

  static const _dot = 26.0;

  @override
  Widget build(BuildContext context) {
    const stages = OrderStage.values;

    return Semantics(
      label: 'Order progress: ${stage.caption}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < stages.length; i++)
            Expanded(
              child: _Step(
                stage: stages[i],
                isDone: stages[i].index < stage.index,
                isCurrent: stages[i] == stage,
                hasLineBefore: i > 0,
                hasLineAfter: i < stages.length - 1,
                lineBeforeDone: stages[i].index <= stage.index,
                lineAfterDone: stages[i].index < stage.index,
              ),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.stage,
    required this.isDone,
    required this.isCurrent,
    required this.hasLineBefore,
    required this.hasLineAfter,
    required this.lineBeforeDone,
    required this.lineAfterDone,
  });

  final OrderStage stage;
  final bool isDone;
  final bool isCurrent;
  final bool hasLineBefore;
  final bool hasLineAfter;
  final bool lineBeforeDone;
  final bool lineAfterDone;

  static const _icons = {
    OrderStage.placed: Icons.receipt_long_outlined,
    OrderStage.confirmed: Icons.thumb_up_alt_outlined,
    OrderStage.preparing: Icons.local_florist_outlined,
    OrderStage.outForDelivery: Icons.local_shipping_outlined,
    OrderStage.delivered: Icons.home_outlined,
  };

  Widget _line(bool done) => Expanded(
        child: Container(height: 2, color: done ? AppColors.plum : AppColors.lineWarm),
      );

  @override
  Widget build(BuildContext context) {
    final reached = isDone || isCurrent;

    return Column(
      children: [
        Row(
          children: [
            hasLineBefore ? _line(lineBeforeDone) : const Spacer(),
            Container(
              width: OrderProgressStepper._dot,
              height: OrderProgressStepper._dot,
              decoration: BoxDecoration(
                color: reached ? AppColors.plum : AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: reached ? AppColors.plum : AppColors.lineWarm, width: 1.5),
                boxShadow: isCurrent
                    ? const [BoxShadow(color: AppColors.rose, blurRadius: 0, spreadRadius: 3.5)]
                    : null,
              ),
              child: Icon(
                isDone ? Icons.check : _icons[stage],
                size: 13,
                color: reached ? AppColors.card : AppColors.faint,
              ),
            ),
            hasLineAfter ? _line(lineAfterDone) : const Spacer(),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          stage.caption,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: AppText.nano.copyWith(
            letterSpacing: 0,
            color: reached ? AppColors.plum : AppColors.faint,
            fontWeight: isCurrent ? FontWeight.w700 : null,
          ),
        ),
      ],
    );
  }
}

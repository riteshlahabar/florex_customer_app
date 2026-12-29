import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../types/quantity_rule.dart';

/// The minus / count / plus control on the product page and on a cart line.
///
/// It moves by the steps of [rule], between its minimum and its largest
/// quantity. It only reports intent: the server owns the stock rules. While
/// [isBusy] the buttons are inert so a fast double tap cannot queue two writes.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    required this.quantity,
    required this.onChanged,
    this.rule = QuantityRule.any,
    this.canIncrease = true,
    this.isBusy = false,
    super.key,
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final QuantityRule rule;

  /// False for a line that has sold out: it can only go down.
  final bool canIncrease;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.lineWarm),
          borderRadius: BorderRadius.circular(AppDimens.radiusXs),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(
              icon: Icons.remove,
              tooltip: 'Decrease quantity',
              onPressed: isBusy || quantity <= rule.min ? null : () => onChanged(rule.decrease(quantity)),
            ),
            SizedBox(
              width: 32,
              child: isBusy
                  ? const Center(
                      child: SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 1.6),
                      ),
                    )
                  : Text(
                      '$quantity',
                      textAlign: TextAlign.center,
                      style: AppText.caption.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            _StepButton(
              icon: Icons.add,
              tooltip: 'Increase quantity',
              onPressed:
                  isBusy || !canIncrease || quantity >= rule.max ? null : () => onChanged(rule.increase(quantity)),
            ),
          ],
        ),
      );
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 34,
        height: 34,
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          iconSize: 16,
          color: AppColors.plum,
          disabledColor: AppColors.faint,
          icon: Icon(icon),
        ),
      );
}

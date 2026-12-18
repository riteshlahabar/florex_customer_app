import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// The minus / count / plus control on a cart line.
///
/// It only reports intent; the cart view-model decides what the quantity
/// becomes, because the server owns the stock rules. While [isBusy] the
/// buttons are inert so a fast double tap cannot queue two writes.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    required this.quantity,
    required this.onChanged,
    this.min = 1,
    this.max = 99,
    this.isBusy = false,
    super.key,
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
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
              onPressed: isBusy || quantity <= min ? null : () => onChanged(quantity - 1),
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
              onPressed: isBusy || quantity >= max ? null : () => onChanged(quantity + 1),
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

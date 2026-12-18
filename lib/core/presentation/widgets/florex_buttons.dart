import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// The filled plum call to action.
///
/// While [isBusy] it shows a spinner and refuses taps, so a double tap can
/// never place two orders.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.isBusy = false,
    this.icon,
    this.height = AppDimens.buttonHeight,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isBusy;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: FilledButton(
          onPressed: isBusy ? null : onPressed,
          child: isBusy
              ? const _Spinner(color: AppColors.card)
              : _Label(label: label, icon: icon),
        ),
      );
}

/// The white button with a plum outline.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.isBusy = false,
    this.icon,
    this.height = AppDimens.buttonHeight,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isBusy;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: OutlinedButton(
          onPressed: isBusy ? null : onPressed,
          child: isBusy
              ? const _Spinner(color: AppColors.plum)
              : _Label(label: label, icon: icon),
        ),
      );
}

/// The small pair of actions on a product card ("VIEW" / "ADD TO CART").
class CardActionButton extends StatelessWidget {
  const CardActionButton({
    required this.label,
    required this.onPressed,
    this.isFilled = false,
    this.isBusy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isFilled;
  final bool isBusy;

  /// No action and not merely busy: drawn muted grey, so "Out of Stock" never
  /// looks like a live dark button.
  bool get isDisabled => onPressed == null && !isBusy;

  @override
  Widget build(BuildContext context) {
    final Color foreground;
    final Color background;
    final Color border;
    if (isDisabled) {
      (foreground, background, border) = (AppColors.faint, AppColors.shell, AppColors.lineWarm);
    } else if (isFilled) {
      (foreground, background, border) = (AppColors.card, AppColors.plum, AppColors.plum);
    } else {
      (foreground, background, border) = (AppColors.plum, AppColors.card, AppColors.plum);
    }

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: isDisabled ? '$label, unavailable' : label,
      excludeSemantics: true,
      child: SizedBox(
        height: 36,
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: border),
            borderRadius: const BorderRadius.all(Radius.circular(AppDimens.radiusXs)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isBusy || isDisabled ? null : onPressed,
            child: Center(
              child: isBusy
                  ? _Spinner(color: foreground, size: 12)
                  : Padding(
                      // Room either side so the label never touches the edge
                      // on a narrow (720px) phone; FittedBox shrinks it instead.
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label.toUpperCase(),
                          style: AppText.buttonSmall.copyWith(color: foreground),
                          maxLines: 1,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An inline text link, plum and bold, as the design draws "Forgot password?".
class LinkButton extends StatelessWidget {
  const LinkButton({required this.label, required this.onPressed, this.color, super.key});

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        child: Text(label, style: AppText.link.copyWith(color: color)),
      );
}

/// A button's label. One too long for its button is drawn smaller rather than
/// cut off: it can end in the amount the customer is about to pay.
class _Label extends StatelessWidget {
  const _Label({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Text(label.toUpperCase(), maxLines: 1);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: icon == null
          ? text
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16),
                const SizedBox(width: AppDimens.gapSm),
                text,
              ],
            ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner({required this.color, this.size = 17});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      );
}

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';

/// A white card with the design's hairline border and soft lift.
class FlorexCard extends StatelessWidget {
  const FlorexCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppDimens.gapMd),
    this.margin,
    this.onTap,
    this.radius = AppDimens.radiusSm,
    this.borderColor = AppColors.line,
    this.hasShadow = true,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final Color borderColor;
  final bool hasShadow;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: hasShadow ? AppDimens.cardShadow : null,
      ),
      child: child,
    );

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: onTap == null
          ? body
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(radius),
              child: body,
            ),
    );
  }
}

/// A blush-tinted panel: the PIN-code box, the delivery promise, a note.
class TintedPanel extends StatelessWidget {
  const TintedPanel({
    required this.child,
    this.color = AppColors.blush,
    this.padding = const EdgeInsets.all(AppDimens.gapMd),
    this.margin,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          border: borderColor == null ? null : Border.all(color: borderColor!),
          borderRadius: BorderRadius.circular(AppDimens.radiusSm),
        ),
        child: child,
      );
}

/// An icon, a Playfair line and a sentence - the "beautifully planned, never
/// rushed" promise strip and its siblings.
class PromiseStrip extends StatelessWidget {
  const PromiseStrip({
    required this.icon,
    required this.title,
    required this.message,
    this.kicker,
    this.color = AppColors.blush,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? kicker;
  final Color color;

  @override
  Widget build(BuildContext context) => TintedPanel(
        color: color,
        padding: const EdgeInsets.all(17),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 23, color: AppColors.berry),
            const SizedBox(width: AppDimens.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (kicker case final String line) ...[
                    Text(line.toUpperCase(), style: AppText.kickerSmall),
                    const SizedBox(height: 5),
                  ],
                  Text(title, style: AppText.h4.copyWith(fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(message, style: AppText.micro),
                ],
              ),
            ),
          ],
        ),
      );
}

/// The two-column divider with a label in the middle ("NEW TO FLOREX?").
class LabelledDivider extends StatelessWidget {
  const LabelledDivider(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDimens.gapXl),
        child: Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimens.gapMd),
              child: Text(
                label.toUpperCase(),
                style: AppText.micro.copyWith(color: AppColors.faint, letterSpacing: 0.8),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
      );
}

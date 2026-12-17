import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../types/money.dart';

/// Price, compare-at price and the saving, laid out as the design draws it.
///
/// Every figure is the server's `display` string - the app never formats or
/// recomputes a currency value.
class PriceLine extends StatelessWidget {
  const PriceLine({
    required this.price,
    this.compareAt,
    this.discountLabel,
    this.priceStyle,
    this.alignment = MainAxisAlignment.start,
    super.key,
  });

  final Money price;
  final Money? compareAt;
  final String? discountLabel;
  final TextStyle? priceStyle;
  final MainAxisAlignment alignment;

  /// True when the compare-at price is worth showing (higher than the price).
  bool get _showsCompareAt => compareAt != null && compareAt!.paise > price.paise;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: alignment,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(price.display, style: priceStyle ?? AppText.price),
          if (_showsCompareAt) ...[
            const SizedBox(width: 6),
            Text(compareAt!.display, style: AppText.priceStruck),
          ],
          if (discountLabel case final String label) ...[
            const SizedBox(width: AppDimens.gapSm),
            Text(
              label,
              style: AppText.micro.copyWith(
                color: AppColors.amberInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      );
}

/// One line of a totals block: a label on the left, an amount on the right.
class TotalRow extends StatelessWidget {
  const TotalRow({
    required this.label,
    required this.value,
    this.isEmphasised = false,
    this.isCredit = false,
    this.note,
    super.key,
  });

  final String label;
  final String value;

  /// The grand total: larger and plum.
  final bool isEmphasised;

  /// A discount: shown in green with a leading minus already in [value].
  final bool isCredit;

  final String? note;

  @override
  Widget build(BuildContext context) {
    final labelStyle = isEmphasised
        ? AppText.caption.copyWith(color: AppColors.plum, fontWeight: FontWeight.w700)
        : AppText.caption;
    final valueStyle = isEmphasised
        ? AppText.price.copyWith(fontSize: 15)
        : AppText.caption.copyWith(
            color: isCredit ? AppColors.green : AppColors.ink,
            fontWeight: FontWeight.w700,
          );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: labelStyle),
                if (note case final String line)
                  Text(line, style: AppText.micro.copyWith(fontSize: 8)),
              ],
            ),
          ),
          const SizedBox(width: AppDimens.gapMd),
          Text(value, style: valueStyle),
        ],
      ),
    );
  }
}

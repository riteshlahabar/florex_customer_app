import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../types/money.dart';
import '../../types/sale_unit.dart';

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
    this.unit,
    super.key,
  });

  final Money price;

  /// Adds " / bundle" after the price when given.
  final SaleUnit? unit;
  final Money? compareAt;
  final String? discountLabel;
  final TextStyle? priceStyle;

  /// True when the compare-at price is worth showing (higher than the price).
  bool get _showsCompareAt => compareAt != null && compareAt!.paise > price.paise;

  @override
  Widget build(BuildContext context) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppDimens.gapSm,
        children: [
          if (unit case final SaleUnit unit)
            UnitPriceText(price: price, unit: unit, style: priceStyle ?? AppText.price)
          else
            Text(price.display, style: priceStyle ?? AppText.price),
          if (_showsCompareAt) Text(compareAt!.display, style: AppText.priceStruck),
          if (discountLabel case final String label)
            Text(
              label,
              style: AppText.micro.copyWith(
                color: AppColors.amberInk,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      );
}

/// "₹500 / bundle": the price in [style], the unit after it a little quieter.
/// One line; ellipsized rather than overflowing a narrow phone.
class UnitPriceText extends StatelessWidget {
  const UnitPriceText({required this.price, required this.unit, this.style, super.key});

  final Money price;
  final SaleUnit unit;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? AppText.price;
    final size = base.fontSize;
    return Text.rich(
      TextSpan(
        text: price.display,
        style: base,
        children: [
          TextSpan(
            text: unit.perUnit,
            style: base.copyWith(
              // Quieter than the price, never below the 11px floor.
              fontSize: size == null ? null : (size * 0.72).clamp(11, size),
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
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
        ? AppText.price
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
                  Text(line, style: AppText.micro),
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
